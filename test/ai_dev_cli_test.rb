# frozen_string_literal: true

require "test_helper"
require_relative "../skills/rails-react-skill/lib/ai_dev/cli"

class AiDevCliTest < AlphaTest
  test "rails scaffold dry-run lists contract path" do
    root = File.expand_path("../scenarios/web-rails/library", __dir__)
    out = capture_io do
      code = AiDev::Cli.run(["--app", root, "--dry-run", "rails:scaffold", "Note", "title:string", "--json"])
      assert_equal 0, code
    end.first
    assert_match(/OK rails:scaffold note/, out)
    assert_match(/contracts\/note\.json/, out)
  end

  test "introspect schema notes returns create_table block" do
    root = File.expand_path("../scenarios/web-rails/library", __dir__)
    out = capture_io do
      code = AiDev::Cli.run(["--app", root, "introspect", "schema", "--table", "notes"])
      assert_equal 0, code
    end.first
    assert_match(/create_table "notes"/, out)
  end
end
