# frozen_string_literal: true

require "test_helper"
require "tmpdir"
require "fileutils"
require "pathname"
require_relative "../skills/rails-react-skill/lib/ai_dev/cli"

class AiDevVerifyTest < AlphaTest
  test "verify returns first minitest failure hunk" do
    Dir.mktmpdir do |dir|
      root = Pathname(dir)
      FileUtils.mkdir_p(root.join("bin"))
      root.join("bin/rails").write("#!/bin/sh\n")
      runner = lambda do |cmd, _r|
        cmd.include?("abort_if_pending") ? ["", 0] : ["Failure: NotesTest#test_create [test/x.rb:12]\nExpected 201, got 422\n\n1 runs\n", 1]
      end
      code, _cmd, _subj, paths, summary, detail = AiDev::Verify.run(root, [], {}, runner: runner)
      assert_equal 1, code
      assert_match(/Failure: NotesTest/, detail)
      refute_match(/1 runs/, detail)
      assert_includes paths, "test/"
      assert_equal "fail", summary
    end
  end
end
