# frozen_string_literal: true

require "test_helper"
require "tmpdir"
require "fileutils"
require "pathname"
require_relative "../skills/rails-react-skill/lib/ai_dev/cli"

class AiDevBrowserVerifyTest < AlphaTest
  test "verify --browser exits 3 when chrome missing" do
    Dir.mktmpdir do |dir|
      root = Pathname(dir)
      FileUtils.mkdir_p(root.join("bin"))
      FileUtils.mkdir_p(root.join("test/support"))
      root.join("bin/rails").write("#!/bin/sh\n")
      root.join("test/support/product_browser.rb").write("# stub\n")
      ENV.delete("ALPHA_CHROME_PATH")
      ENV.delete("BROWSER_PATH")
      ENV.delete("CHROME_PATH")
      runner = ->(_cmd, _r) { ["", 0] }
      code, _c, subject, = AiDev::Verify.run(root, ["--browser"], {}, runner: runner)
      assert_equal 3, code
      assert_equal "browser", subject
    end
  end

  test "verify --browser runs product tests when chrome set" do
    Dir.mktmpdir do |dir|
      root = Pathname(dir)
      FileUtils.mkdir_p(root.join("bin"))
      FileUtils.mkdir_p(root.join("test/support"))
      chrome = root.join("fake-chrome")
      chrome.write("#!/bin/sh\n")
      FileUtils.chmod(0o755, chrome)
      root.join("bin/rails").write("#!/bin/sh\n")
      root.join("test/support/product_browser.rb").write("# stub\n")
      ENV["ALPHA_CHROME_PATH"] = chrome.to_s
      seen = []
      runner = lambda do |cmd, _r|
        seen << cmd
        ["", 0]
      end
      code, = AiDev::Verify.run(root, ["--browser"], {}, runner: runner)
      assert_equal 0, code
      assert seen.any? { |c| c.include?("test/product") }
    ensure
      ENV.delete("ALPHA_CHROME_PATH")
    end
  end
end
