# frozen_string_literal: true

require "test_helper"
require "json"
require "open3"

class Qwen4EngineAndTelemetryTest < AlphaTest
  test "models.ini defines qwen4 presets without changing qwen36 load-mode mlock default" do
    ini_path = File.expand_path("../engine/models.ini", __dir__)
    sections = Alpha::InferenceTarget.parse_ini(ini_path)

    assert sections.key?("qwen4")
    assert sections.key?("qwen4-128k")
    assert sections.key?("qwen4-nomtp")
    assert sections.key?("qwen4-ubatch-2048")
    assert sections.key?("qwen4-stdkv")
    assert_equal "${QWEN4_GGUF}", sections["qwen4"]["model"]
    assert_equal "mmap", sections["qwen4"]["load-mode"]
    assert_equal "1", sections["qwen4"]["parallel"]
    assert_equal "1024", sections["qwen4"]["ubatch-size"]
    assert_equal "2048", sections["qwen4-ubatch-2048"]["ubatch-size"]
    assert_equal "131072", sections["qwen4-128k"]["ctx-size"]
    assert_equal "none", sections["qwen4-nomtp"]["spec-type"]
    assert_equal "draft-mtp", sections["qwen4"]["spec-type"]
    assert_equal "2", sections["qwen4"]["spec-draft-n-max"]
    assert_equal "turbo4", sections["qwen4"]["cache-type-k"]
    assert_equal "turbo3", sections["qwen4"]["cache-type-v"]

    std = sections["qwen4-stdkv"]
    assert_equal "${QWEN4_GGUF}", std["model"]
    assert_equal "mmap", std["load-mode"]
    assert_equal "1", std["parallel"]
    assert_equal "131072", std["ctx-size"]
    assert_equal "1024", std["ubatch-size"]
    assert_equal "256", std["cache-reuse"]
    assert_equal "q8_0", std["cache-type-k"]
    assert_equal "q4_0", std["cache-type-v"]
    assert_equal "on", std["flash-attn"]
    assert_equal "draft-mtp", std["spec-type"]
    assert_equal "2", std["spec-draft-n-max"]
    assert_equal "true", std["cpu-moe"]
    refute_equal "turbo4", std["cache-type-k"]
    refute_equal "turbo3", std["cache-type-v"]

    # Unchanged Qwen 3.6 behavior from [*] inheritance + section
    assert_equal "mlock", sections["*"]["load-mode"]
    assert_equal "262144", sections["qwen36-coder"]["ctx-size"]
    refute sections["qwen36-coder"].key?("load-mode") # still inherits mlock
  end

  test "ini2args expands QWEN4_GGUF and fails loud when unset" do
    ini = File.expand_path("../engine/models.ini", __dir__)
    script = File.expand_path("../engine/bin/ini2args.py", __dir__)

    out, err, st = Open3.capture3(
      { "QWEN4_GGUF" => "/tmp/operator-qwen4.gguf" },
      "python3", script, ini, "qwen4", "--get", "model"
    )
    assert st.success?, err
    assert_equal "/tmp/operator-qwen4.gguf", out.strip

    _out2, err2, st2 = Open3.capture3(
      { "QWEN4_GGUF" => "" },
      "python3", script, ini, "qwen4", "--get", "model"
    )
    refute st2.success?
    assert_match(/QWEN4_GGUF/, err2)
  end

  test "FlagCheck fails loud on missing turbo and draft-max tokens" do
    args = [
      "--cache-type-k", "turbo4",
      "--cache-type-v", "turbo3",
      "--spec-type", "draft-mtp",
      "--spec-draft-n-max", "2",
      "--cpu-moe",
      "--ubatch-size", "1024",
      "--cache-reuse", "256",
      "--load-mode", "mmap"
    ]
    help_ok = <<~HELP
      --cpu-moe
      --ubatch-size
      --cache-reuse
      --load-mode
      --spec-type
      --spec-draft-n-max
      turbo4 turbo3 turbo2
    HELP
    ok = Alpha::Engine::FlagCheck.verify(args, help: help_ok)
    assert ok.ok, ok.missing.inspect

    help_bad = <<~HELP
      --cpu-moe
      --ubatch-size
      --cache-reuse
      --load-mode
      --spec-type
    HELP
    bad = Alpha::Engine::FlagCheck.verify(args, help: help_bad)
    refute bad.ok
    assert bad.missing.any? { |m| m.include?("turbo4") }
    assert bad.missing.any? { |m| m.include?("spec-draft-n-max") }
  end

  test "FlagCheck accepts qwen4-stdkv args on JARVIS-like help without turbo" do
    args = [
      "--cache-type-k", "q8_0",
      "--cache-type-v", "q4_0",
      "--spec-type", "draft-mtp",
      "--spec-draft-n-max", "2",
      "--cpu-moe",
      "--ubatch-size", "1024",
      "--cache-reuse", "256",
      "--load-mode", "mmap",
      "--flash-attn", "on"
    ]
    # llama-server 0.7.0-dev build 11669 surface (no turbo4/3/2)
    help = <<~HELP
      --cpu-moe
      --n-cpu-moe
      --ubatch-size
      --cache-reuse
      --load-mode
      --spec-type
      --spec-draft-n-max
      --cache-type-k
      --cache-type-v
      --flash-attn
    HELP
    res = Alpha::Engine::FlagCheck.verify(args, help: help)
    assert res.ok, res.missing.inspect
  end

  test "Smoke::Timings extracts prefill decode and MTP fields" do
    body = {
      "timings" => {
        "prompt_per_second" => 120.5,
        "predicted_per_second" => 18.2,
        "draft_n" => 10,
        "draft_n_accepted" => 7
      }
    }
    perf = Alpha::Smoke::Timings.from_response(body)
    assert_in_delta 120.5, perf[:prefill_tok_s], 0.001
    assert_in_delta 18.2, perf[:decode_tok_s], 0.001
    assert_equal 10, perf[:mtp_draft_tokens]
    assert_equal 7, perf[:mtp_accepted_tokens]
    assert_in_delta 0.7, perf[:mtp_acceptance_rate], 0.001
  end

  test "Report aggregate includes wall_min_total and mtp_by_temperature" do
    records = [
      {
        task_name: "a", kind: "graded", pass: true, pass_at_1: true, scored: true, invalid: false,
        credit: 1.0, failure_class: "none", tool_calls: 0, wall_ms: 120_000,
        temperature: 0.0, prefill_tok_s: 100.0, decode_tok_s: 20.0,
        mtp_draft_tokens: 8, mtp_accepted_tokens: 6, mtp_acceptance_rate: 0.75,
        graders: []
      },
      {
        task_name: "b", kind: "graded", pass: true, pass_at_1: true, scored: true, invalid: false,
        credit: 1.0, failure_class: "none", tool_calls: 0, wall_ms: 60_000,
        temperature: 1.0, prefill_tok_s: 90.0, decode_tok_s: 15.0,
        mtp_draft_tokens: 10, mtp_accepted_tokens: 4, mtp_acceptance_rate: 0.4,
        graders: []
      }
    ]
    target = Alpha::InferenceTarget.new(
      base_url: "http://127.0.0.1:8080/v1",
      model_id: "qwen4",
      engine_preset: "qwen4"
    )
    run_id = "test-qwen4-mtp-#{Time.now.to_i}"
    res = Alpha::Report.build(
      run_id,
      scenario: "qwen36-daily",
      model_id: "qwen4",
      prompt_preset: "shipping",
      inference_target: target,
      task_records: records,
      suite_complete: true,
      generation_params: { "temperature" => 0.0 }
    )
    agg = res[:payload]["aggregate"]
    assert_in_delta 3.0, agg["wall_min_total"], 0.001
    assert agg["mtp_by_temperature"].key?("0.0")
    assert agg["mtp_by_temperature"].key?("1.0")
    assert_in_delta 0.75, agg["mtp_by_temperature"]["0.0"]["acceptance_rate"], 0.001
    assert_in_delta 0.4, agg["mtp_by_temperature"]["1.0"]["acceptance_rate"], 0.001
    task0 = res[:payload]["tasks"].first
    assert task0.key?("wall_min")
    assert_equal 0.0, task0["temperature"]

    FileUtils.rm_rf(File.dirname(res[:summary_path]))
    FileUtils.rm_f(res[:report_path])
  end

  test "Smoke run against mock server records temperature and timings" do
    server = start_mock_openai_server
    begin
      ENV["OPENAI_BASE_URL"] = "http://127.0.0.1:#{server[:port]}/v1"
      Alpha.reset_config!
      help = <<~HELP
        --cpu-moe --ubatch-size --cache-reuse --load-mode --spec-type --spec-draft-n-max turbo4 turbo3
      HELP
      args = %w[--cpu-moe --ubatch-size 1024 --cache-reuse 256 --load-mode mmap --spec-type draft-mtp --spec-draft-n-max 2 --cache-type-k turbo4 --cache-type-v turbo3]
      res = Alpha::Smoke.run(
        model_id: "qwen4",
        temperature: 0.0,
        preset_args: args,
        help_text: help
      )
      assert res.ok, res.detail
      assert_equal 0.0, res.temperature
      assert_in_delta 111.0, res.prefill_tok_s, 0.1
      assert_in_delta 22.0, res.decode_tok_s, 0.1
      assert_equal 5, res.mtp_draft_tokens
      assert_equal 4, res.mtp_accepted_tokens
      assert res.wall_ms >= 0
    ensure
      server[:stop].call
      ENV.delete("OPENAI_BASE_URL")
      Alpha.reset_config!
    end
  end

  test "SYSTEM.md requires plan-first before coding" do
    text = File.read(File.expand_path("../harness/pi/SYSTEM.md", __dir__))
    assert_match(/Plan-first/i, text)
    assert_match(/before reading full reference docs/i, text)
    assert_match(/read.*write.*edit.*bash/i, text)
  end

  private

    def start_mock_openai_server
      require "socket"
      server = TCPServer.new("127.0.0.1", 0)
      port = server.addr[1]
      stop = false
      thread = Thread.new do
        until stop
          begin
            client = server.accept
          rescue IOError, Errno::EBADF
            break
          end
          Thread.new(client) do |sock|
            req = +""
            while (line = sock.gets)
              req << line
              break if line == "\r\n"
            end
            content_length = req[/Content-Length:\s*(\d+)/i, 1].to_i
            sock.read(content_length) if content_length.positive?
            body = if req.include?("GET /v1/models")
              JSON.generate({ "data" => [{ "id" => "qwen4" }] })
            else
              JSON.generate({
                "choices" => [{ "message" => { "content" => "pong" } }],
                "usage" => { "prompt_tokens" => 12, "completion_tokens" => 1 },
                "timings" => {
                  "prompt_per_second" => 111.0,
                  "predicted_per_second" => 22.0,
                  "draft_n" => 5,
                  "draft_n_accepted" => 4
                }
              })
            end
            sock.write(
              "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n" \
              "Content-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}"
            )
            sock.close
          rescue StandardError
            # ignore mock client errors
          end
        end
      end
      { port: port, stop: lambda {
        stop = true
        begin
          server.close
        rescue StandardError
          nil
        end
        thread.join(2)
      } }
    end
end
