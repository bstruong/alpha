# frozen_string_literal: true

require "test_helper"
require "tmpdir"
require "fileutils"
require "pathname"
require_relative "../skills/rails-react-skill/lib/ai_dev/cli"

class AiDevReactScaffoldTest < AlphaTest
  test "react scaffold from contract writes tsx and hook" do
    Dir.mktmpdir do |dir|
      root = Pathname(dir)
      root.join("package.json").write("{}")
      root.join("tsconfig.json").write("{}")
      FileUtils.mkdir_p(root.join("contracts"))
      root.join("contracts/note.json").write(File.read(File.expand_path("../skills/rails-react-skill/contracts/note.example.json", __dir__)))

      out = capture_io do
        code = AiDev::Cli.run([
          "--app", dir, "react:scaffold", "NoteCard", "--ts", "--hook", "useNoteCard",
          "--contract", "contracts/note.json"
        ])
        assert_equal 0, code
      end.first
      assert_match(/OK react:scaffold NoteCard/, out)
      body = root.join("src/components/NoteCard.tsx").read
      assert_match(/title: string/, body)
      assert_match(/tag: string/, body)
      assert_predicate root.join("src/hooks/useNoteCard.ts"), :file?
    end
  end
end
