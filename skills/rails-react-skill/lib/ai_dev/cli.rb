# frozen_string_literal: true

require "json"
require "optparse"
require "pathname"
require "digest"
require "shellwords"
require_relative "scaffold"
require_relative "react_scaffold"
require_relative "verify"

module AiDev
  module Cli
    OK, FAIL, USAGE, ENVX = 0, 1, 2, 3
    module_function

    def run(argv)
      opts = { app: ".", format: "text", max_bytes: 12_000, dry_run: false }
      p = OptionParser.new do |o|
        o.on("--app DIR") { |v| opts[:app] = v }
        o.on("--format F") { |v| opts[:format] = v }
        o.on("--max-bytes N", Integer) { |v| opts[:max_bytes] = v }
        o.on("--dry-run") { opts[:dry_run] = true }
      end
      p.order!(argv)
      cmd = argv.shift
      return warn(p) || USAGE if cmd.nil? || cmd == "help"

      root = Pathname(opts[:app]).expand_path
      case cmd
      when "doctor" then doctor(root, opts)
      when "introspect" then introspect(root, argv, opts)
      when "rails:scaffold" then rails_scaffold(root, argv, opts)
      when "react:scaffold" then react_scaffold(root, argv, opts)
      when "verify" then verify(root, argv, opts)
      else emit("FAIL", cmd, "?", [], "unknown", opts, USAGE)
      end
    end

    def verify(root, argv, opts)
      code, cmd, subject, paths, summary, detail = AiDev::Verify.run(root, argv, opts)
      emit(code == OK ? "OK" : "FAIL", cmd, subject, paths, summary, opts, code, detail)
    end

    def doctor(root, opts)
      pin = root.join("skills/.ai-dev-pin.json")
      return emit("OK", "doctor", "nopin", [], "no pin", opts) unless pin.file?

      data = JSON.parse(pin.read)
      Array(data["files"]).each do |rel|
        actual = root.join(rel).file? ? Digest::SHA256.hexdigest(root.join(rel).binread) : nil
        return emit("FAIL", "doctor", "drift", [rel], "hash mismatch", opts, FAIL) if actual != data.dig("hashes", rel)
      end
      emit("OK", "doctor", "pin", data["files"], "ok", opts)
    end

    def introspect(root, argv, opts)
      kind = argv.shift
      case kind
      when "schema"
        table = nil
        OptionParser.new { |o| o.on("--table T") { |v| table = v } }.parse!(argv)
        schema = root.join("db/schema.rb")
        return emit("FAIL", "introspect", "schema", [], "no schema", opts, ENVX) unless schema.file?

        body = table && !table.empty? ? (schema.read[/create_table "#{Regexp.escape(table)}".*?end/m] || "missing") : schema.lines.grep(/create_table|t\./).first(40).join
        emit("OK", "introspect", "schema", ["db/schema.rb"], "table=#{table}", opts, OK, body)
      when "routes"
        g = nil
        OptionParser.new { |o| o.on("--grep P") { |v| g = v } }.parse!(argv)
        rails = root.join("bin/rails")
        return emit("FAIL", "introspect", "routes", [], "no rails", opts, ENVX) unless rails.file?

        out = `#{rails} routes #{g ? "-g #{Shellwords.escape(g)}" : ""} 2>&1`
        emit("OK", "introspect", "routes", ["config/routes.rb"], "grep=#{g}", opts, OK, out)
      when "contract"
        n = nil
        OptionParser.new { |o| o.on("--name N") { |v| n = v } }.parse!(argv)
        path = root.join("contracts/#{n}.json")
        return emit("FAIL", "introspect", "contract", [], "missing", opts, ENVX) unless path.file?

        emit("OK", "introspect", "contract", [path.relative_path_from(root).to_s], n.to_s, opts, OK, path.read)
      when "types"
        pat = nil
        OptionParser.new { |o| o.on("--name P") { |v| pat = v } }.parse!(argv)
        return emit("FAIL", "introspect", "types", [], "no tsconfig", opts, ENVX) unless root.join("tsconfig.json").file?

        rx = /(?:export\s+(?:type|interface)\s+|type\s+|interface\s+)(\w+)/
        hits = Dir[root.join("src/**/*.{ts,tsx}").to_s].flat_map { |f| File.read(f).scan(rx).flatten.map { |n| "#{n}@#{Pathname(f).relative_path_from(root)}" } }
        hits.select! { |h| h.match?(/#{Regexp.escape(pat)}/i) } if pat && !pat.empty?
        emit("OK", "introspect", "types", ["src/"], "name=#{pat}", opts, OK, hits.first(40).join("\n"))
      else emit("FAIL", "introspect", kind.to_s, [], "schema|routes|types|contract", opts, USAGE)
      end
    end

    def react_scaffold(root, argv, opts)
      name = argv.shift
      return emit("FAIL", "react:scaffold", "", [], "NAME required", opts, USAGE) if name.to_s.empty?

      ts = root.join("tsconfig.json").file?
      hook = nil
      contract = nil
      OptionParser.new do |o|
        o.on("--ts") { ts = true }
        o.on("--js") { ts = false }
        o.on("--hook H") { |v| hook = v }
        o.on("--contract P") { |v| contract = v }
      end.permute!(argv)
      return emit("FAIL", "react:scaffold", name, [], "no package.json", opts, ENVX) unless root.join("package.json").file? || opts[:dry_run]

      paths = AiDev::ReactScaffold.apply(root, name: name, ts: ts, hook: hook, contract: contract, dry_run: opts[:dry_run])
      emit("OK", "react:scaffold", name, paths, "ts=#{ts} hook=#{hook} contract=#{contract} dry_run=#{opts[:dry_run]}", opts)
    end

    def rails_scaffold(root, argv, opts)
      name = argv.shift
      return emit("FAIL", "rails:scaffold", "", [], "NAME required", opts, USAGE) if name.to_s.empty?

      actions = "index,create"
      json = false
      OptionParser.new { |o| o.on("--actions L") { |v| actions = v }; o.on("--json") { json = true } }.permute!(argv)
      fields = argv.reject { |a| a.start_with?("-") }
      u = name.split("/").last.gsub(/([a-z])([A-Z])/, '\\1_\\2').downcase
      paths = ["app/models/#{u}.rb", "db/migrate/*_create_#{u}s.rb", "app/controllers/#{u}s_controller.rb", "config/routes.rb"]
      paths << "contracts/#{u}.json" if json
      detail = "actions=#{actions} fields=#{fields.join(" ")} json=#{json} dry_run=#{opts[:dry_run]}"
      return emit("OK", "rails:scaffold", u, paths, detail, opts) if opts[:dry_run]
      return emit("FAIL", "rails:scaffold", u, [], "no rails", opts, ENVX) unless root.join("bin/rails").file? && root.join("config/application.rb").file?

      written = AiDev::Scaffold.apply(root, name: name, fields: fields, actions: actions, json: json)
      emit("OK", "rails:scaffold", u, written, detail, opts)
    end

    def emit(status, cmd, subject, paths, summary, opts, code = OK, detail = "")
      body = detail.to_s
      body = body.byteslice(0, opts[:max_bytes]) if body.bytesize > opts[:max_bytes]
      if opts[:format] == "json"
        puts JSON.generate(status: status, command: cmd, subject: subject, paths: paths, summary: summary, detail: body)
      else
        puts "#{status} #{cmd} #{subject}\npaths: #{paths.join(",")}\nsummary: #{summary}\n---\n#{body}"
      end
      code
    end
  end
end
