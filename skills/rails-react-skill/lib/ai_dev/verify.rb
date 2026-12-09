# frozen_string_literal: true

require "open3"
require "json"
require "timeout"
require "digest"
require "optparse"
require "fileutils"

module AiDev
  module Verify
    OK, FAIL, USAGE, ENVX = 0, 1, 2, 3
    module_function

    def run(root, argv, opts, runner: method(:capture))
      f = { rails: false, react: false, browser: false, fast: false, screenshot: false }
      OptionParser.new do |o|
        %i[rails react browser fast screenshot].each { |k| o.on("--#{k}") { f[k] = true } }
      end.permute!(argv)
      rails = f[:rails] || root.join("bin/rails").file?
      react = f[:react] || root.join("package.json").file?
      return [ENVX, "verify", "env", [], "no rails/react app", ""] unless rails || react

      paths = []
      if rails
        code, hunk, paths = rails_steps(root, f, runner, paths)
        return [code, "verify", "rails", paths, "fail", hunk] if code != OK
      end
      if react
        code, hunk, paths = react_steps(root, f, runner, paths)
        return [code, "verify", "react", paths, "fail", hunk] if code != OK
      end
      if f[:browser]
        code, hunk, paths = browser_steps(root, f, runner, paths, rails)
        return [code, "verify", "browser", paths, "fail", hunk] if code != OK
      end
      drift = pin_drift(root)
      return [FAIL, "verify", "drift", drift, "pin mismatch", drift.join("\n")] if drift.any?

      [OK, "verify", "ok", paths, "pass", ""]
    end

    def browser_steps(root, f, runner, paths, rails)
      return [ENVX, "React --browser needs Cuprite path (not available)\n", paths] unless rails
      return [ENVX, "missing test/support/product_browser.rb\n", paths] unless root.join("test/support/product_browser.rb").file?

      chrome = ENV["ALPHA_CHROME_PATH"] || ENV["BROWSER_PATH"] || ENV["CHROME_PATH"]
      chrome_ok = chrome && File.executable?(chrome)
      unless chrome_ok
        ac = root.join("lib/alpha_chrome.rb")
        if ac.file?
          # Prefer library helper when present; still hint ALPHA_CHROME_PATH on miss.
          begin
            require ac.to_s
            chrome_ok = !!AlphaChrome.path
          rescue LoadError, NameError
            chrome_ok = false
          end
        end
      end
      return [ENVX, "Chrome missing — set ALPHA_CHROME_PATH\n", paths] unless chrome_ok

      if f[:screenshot]
        dir = root.join("tmp/ai-dev")
        FileUtils.mkdir_p(dir)
        paths += ["tmp/ai-dev/"]
      end
      out, st = runner.call("bin/rails test test/product", root)
      return [FAIL, hunk(out), paths + ["test/product"]] unless st.zero?

      [OK, "", paths + ["test/product"]]
    end

    def rails_steps(root, f, runner, paths)
      if root.join("bin/rspec").file? || (root.join("spec").directory? && gem?(root, "rspec"))
        return [FAIL, "SKIP rspec (not yet supported)\n", paths]
      end
      out, st = runner.call("bin/rails db:abort_if_pending_migrations", root)
      return [FAIL, hunk(out), paths + ["db/schema.rb"]] unless st.zero?

      cmd = f[:fast] && ENV["AI_DEV_TEST"] ? "bin/rails test #{ENV['AI_DEV_TEST']}" : "bin/rails test"
      out, st = runner.call(cmd, root)
      return [FAIL, hunk(out), paths + ["test/"]] unless st.zero?

      if root.join(".rubocop.yml").file? || gem?(root, "rubocop")
        out, st = runner.call("bundle exec rubocop", root)
        return [FAIL, hunk(out), paths + [".rubocop.yml"]] unless st.zero?
      end
      missing = nomock_gaps(root)
      return [FAIL, "missing DB-backed tests: #{missing.join(',')}\n", paths + missing] if missing.any?

      [OK, "", paths + ["test/"]]
    end

    def nomock_gaps(root)
      Dir[root.join("contracts/*.json").to_s].filter_map do |c|
        data = JSON.parse(File.read(c))
        name = data["name"].to_s
        cls = name.split("_").map(&:capitalize).join
        table = data["resource"] || "#{name}s"
        candidates = ["test/integration/#{table}_test.rb", "test/controllers/#{table}_controller_test.rb"]
        hit = candidates.find { |rel| root.join(rel).file? && root.join(rel).read.include?(cls) }
        hit ? nil : candidates.first
      end
    end

    def react_steps(root, f, runner, paths)
      out, st = runner.call("npm test", root)
      return [FAIL, hunk(out), paths + ["package.json"]] unless st.zero?

      pkg = begin
        JSON.parse(root.join("package.json").read)
      rescue StandardError
        {}
      end
      if !f[:fast] && pkg.dig("scripts", "test:product") && Dir[root.join("vitest.product.config.*").to_s].any?
        out, st = runner.call("npm run test:product", root)
        return [FAIL, hunk(out), paths] unless st.zero?
      end
      if root.join("tsconfig.json").file?
        out, st = runner.call("npx tsc -b --pretty false --noEmit", root)
        return [FAIL, hunk(out), paths + ["tsconfig.json"]] unless st.zero?
      end
      [OK, "", paths + ["package.json"]]
    end

    def hunk(out)
      text = out.to_s
      m = text.match(/Failure:.*?(?:\n\n|\z)/m) || text.match(/FAIL\s+\S[\s\S]*?(?:\n\n|\z)/)
      (m ? m[0] : text.lines.last(30).join).lines.first(40).join
    end

    def pin_drift(root)
      pin = root.join("skills/.ai-dev-pin.json")
      return [] unless pin.file?

      data = JSON.parse(pin.read)
      Array(data["files"]).filter_map do |rel|
        actual = root.join(rel).file? ? Digest::SHA256.hexdigest(root.join(rel).binread) : nil
        rel if actual != data.dig("hashes", rel)
      end
    end

    def gem?(root, name)
      g = root.join("Gemfile")
      g.file? && g.read.match?(/\b#{Regexp.escape(name)}\b/)
    end

    def capture(cmd, root)
      t = (ENV["AI_DEV_VERIFY_TIMEOUT_S"] || 120).to_i
      Timeout.timeout(t) do
        out, st = Open3.capture2e(cmd, chdir: root.to_s)
        [out, st.exitstatus || 1]
      end
    rescue Timeout::Error
      ["timeout after #{t}s", 4]
    end
  end
end
