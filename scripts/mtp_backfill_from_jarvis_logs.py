#!/usr/bin/env python3
"""BACKFILL MTP + tok/s from JARVIS logs vs run_manifest windows."""
from __future__ import annotations
import argparse, json, re, statistics, sys
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path

DRAFT = re.compile(
    r"^(?P<ts>\S+).*draft acceptance\s+=\s+(?P<rate>[0-9.]+)\s+\(\s*(?P<acc>\d+)\s+accepted\s+/\s+(?P<gen>\d+)"
)
PROMPT = re.compile(r"^(?P<ts>\S+).*prompt processing,.*/\s+(?P<tok_s>[0-9.]+)\s+tokens per second")
DECODE = re.compile(r"^(?P<ts>\S+).*\|\s+task\s+(?P<task>\d+)\s+\|\s+n_gen\s+=\s+\d+,\s+tg\s+=\s+(?P<tok_s>[0-9.]+)\s+t/s")


def pts(raw: str) -> datetime:
    if raw.endswith("Z"):
        raw = raw[:-1] + "+00:00"
    if "." in raw:
        h, r = raw.split(".", 1)
        dig = "".join(c for c in r if c.isdigit())
        tz = "".join(c for c in r if not c.isdigit())
        raw = f"{h}.{(dig+'000000')[:6]}{tz}"
    return datetime.fromisoformat(raw)


def aw(dt: datetime) -> datetime:
    return dt if dt.tzinfo else dt.replace(tzinfo=timezone.utc)


def mean(xs):
    return round(statistics.fmean(xs), 4) if xs else None


def parse_log(path: Path):
    d, p, g = [], [], []
    for line in path.open(errors="replace"):
        if m := DRAFT.search(line):
            d.append((pts(m["ts"]), int(m["acc"]), int(m["gen"])))
        elif m := PROMPT.search(line):
            p.append((pts(m["ts"]), float(m["tok_s"])))
        elif m := DECODE.search(line):
            g.append((pts(m["ts"]), int(m["task"]), float(m["tok_s"])))
    return d, p, g


def arm_of(rid: str) -> str:
    return "noaidev" if "noaidev" in rid else ("aidev" if "aidev" in rid else "unknown")


def load_wins(root: Path, prefs, arms):
    out = []
    for d in sorted(root.iterdir()):
        if not d.is_dir() or (prefs and not any(d.name.startswith(x) for x in prefs)):
            continue
        man, sm = d / "run_manifest.json", d / "summary.json"
        if not man.exists():
            continue
        m = json.loads(man.read_text())
        if not (m.get("started_at") and m.get("finished_at")):
            continue
        arm = arm_of(d.name)
        if arms and arm not in arms:
            continue
        sc, pr = m.get("scenario") or "unknown", "unknown"
        if sm.exists():
            s = json.loads(sm.read_text())
            sc = s.get("scenario") or sc
            pr = (s.get("status") or {}).get("prompt_preset") or pr
        out.append(
            {
                "run_id": d.name,
                "arm": arm,
                "scenario": sc,
                "profile": pr,
                "start": datetime.fromisoformat(m["started_at"].replace("Z", "+00:00")),
                "end": datetime.fromisoformat(m["finished_at"].replace("Z", "+00:00")),
            }
        )
    return out


def inw(ts, a, b):
    return aw(a) <= aw(ts) <= aw(b)


def coverage(a, b, ls, le):
    if not ls or not le:
        return 0.0
    full = (aw(b) - aw(a)).total_seconds()
    return round(max(0.0, (min(aw(b), aw(le)) - max(aw(a), aw(ls))).total_seconds()) / full, 4) if full else 0.0


def dagg(evs):
    if not evs:
        return 0, None, 0, 0
    acc, gen = sum(e[1] for e in evs), sum(e[2] for e in evs)
    return len(evs), (round(acc / gen, 4) if gen else None), acc, gen


def gagg(evs):
    last = {t: tok for _, t, tok in evs}
    return mean(list(last.values())) if last else None


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--log", type=Path, required=True)
    ap.add_argument("--runs-root", type=Path, required=True)
    ap.add_argument("--since-prefix", action="append", default=[])
    ap.add_argument("--arm", action="append", default=[])
    ap.add_argument("--gap-note", default="See caller notes for coverage gaps.")
    ap.add_argument("--md-out", type=Path)
    ap.add_argument("--json-out", type=Path)
    a = ap.parse_args(argv)

    drafts, prompts, decodes = parse_log(a.log)
    times = [e[0] for e in drafts + prompts + decodes]
    ls, le = (min(times), max(times)) if times else (None, None)
    wins = load_wins(a.runs_root, a.since_prefix, set(a.arm) or None)
    suites, buckets = [], defaultdict(lambda: {"d": [], "p": [], "g": [], "n": 0, "c": []})
    for w in wins:
        d = [e for e in drafts if inw(e[0], w["start"], w["end"])]
        p = [e for e in prompts if inw(e[0], w["start"], w["end"])]
        g = [e for e in decodes if inw(e[0], w["start"], w["end"])]
        n, rate, acc, gen = dagg(d)
        c = coverage(w["start"], w["end"], ls, le)
        suites.append(
            {
                "label": "BACKFILLED",
                "arm": w["arm"],
                "scenario": w["scenario"],
                "profile": w["profile"],
                "run_id": w["run_id"],
                "window_coverage": c,
                "mtp_acceptance_rate": rate,
                "accepted_tokens": acc,
                "draft_tokens": gen,
                "n_draft_events": n,
                "prefill_tok_s_mean": mean([e[1] for e in p]),
                "decode_tok_s_mean": gagg(g),
            }
        )
        b = buckets[w["arm"]]
        b["d"] += d
        b["p"] += p
        b["g"] += g
        b["n"] += 1
        b["c"].append(c)

    arms = []
    for arm, b in sorted(buckets.items()):
        n, rate, acc, gen = dagg(b["d"])
        cs = b["c"]
        note = (
            "full (within log)"
            if cs and min(cs) >= 0.999
            else ("none (outside log)" if cs and max(cs) == 0 else f"partial ({min(cs):.2f}–{max(cs):.2f})")
        )
        arms.append(
            {
                "label": "BACKFILLED",
                "arm": arm,
                "suites": b["n"],
                "coverage_note": note,
                "mtp_acceptance_rate": rate,
                "accepted_tokens": acc,
                "draft_tokens": gen,
                "prefill_tok_s_mean": mean([e[1] for e in b["p"]]),
                "decode_tok_s_mean": gagg(b["g"]),
                "n_draft_events": n,
            }
        )

    md = [
        "# BACKFILLED: MTP + tok/s from JARVIS logs",
        "",
        f"- Log: `{a.log}`",
        f"- Coverage: `{ls}` → `{le}`",
        f"- Gap: {a.gap_note}",
        "- Align: run_manifest started_at/finished_at",
        "",
        "## Per arm",
        "",
        "| Arm | Suites | Coverage | MTP | acc/gen | Prefill | Decode | N |",
        "| --- | ---: | --- | ---: | --- | ---: | ---: | ---: |",
    ]
    for r in arms:
        md.append(
            f"| {r['arm']} | {r['suites']} | {r['coverage_note']} | {r['mtp_acceptance_rate']} | "
            f"{r['accepted_tokens']}/{r['draft_tokens']} | {r['prefill_tok_s_mean']} | {r['decode_tok_s_mean']} | {r['n_draft_events']} |"
        )
    md += ["", "## Per suite", "", "| Arm | Suite | Profile | Run | Cov | MTP | Prefill | Decode | N |", "| --- | --- | --- | --- | ---: | ---: | ---: | ---: | ---: |"]
    for r in suites:
        md.append(
            f"| {r['arm']} | {r['scenario']} | {r['profile']} | `{r['run_id']}` | {r['window_coverage']} | "
            f"{r['mtp_acceptance_rate']} | {r['prefill_tok_s_mean']} | {r['decode_tok_s_mean']} | {r['n_draft_events']} |"
        )
    text = "\n".join(md) + "\n"
    a.md_out.write_text(text) if a.md_out else sys.stdout.write(text)
    if a.json_out:
        a.json_out.write_text(
            json.dumps(
                {
                    "label": "BACKFILLED",
                    "log": str(a.log),
                    "log_start": ls.isoformat() if ls else None,
                    "log_end": le.isoformat() if le else None,
                    "gap_note": a.gap_note,
                    "arms": arms,
                    "suites": suites,
                },
                indent=2,
            )
            + "\n"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
