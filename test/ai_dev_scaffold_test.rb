# frozen_string_literal: true

require "test_helper"
require "tmpdir"
require "fileutils"
require "pathname"
require_relative "../skills/rails-react-skill/lib/ai_dev/cli"

class AiDevScaffoldTest < AlphaTest
  test "mutating rails scaffold writes contract and controller" do
    Dir.mktmpdir do |dir|
      root = Pathname(dir)
      FileUtils.mkdir_p(root.join("bin"))
      FileUtils.mkdir_p(root.join("config"))
      root.join("bin/rails").write("#!/bin/sh\n")
      root.join("config/application.rb").write("module App; class Application; end; end\n")
      root.join("config/routes.rb").write("Rails.application.routes.draw do\nend\n")

      out = capture_io do
        code = AiDev::Cli.run([
          "--app", dir, "rails:scaffold", "Widget", "title:string", "tag:string",
          "--actions", "index,create", "--json"
        ])
        assert_equal 0, code
      end.first

      assert_match(/OK rails:scaffold widget/, out)
      assert_match(/contracts\/widget\.json/, out)
      contract = JSON.parse(root.join("contracts/widget.json").read)
      assert_equal %w[id title tag], contract.dig("json", "only")
      ctrl = root.join("app/controllers/widgets_controller.rb").read
      assert_match(/render json:.*as_json\(only:/, ctrl)
      assert_includes root.join("config/routes.rb").read, "resources :widgets"
      assert_predicate root.join("app/models/widget.rb"), :file?
      assert Dir[root.join("db/migrate/*_create_widgets.rb").to_s].any?
      assert_predicate root.join("test/integration/widgets_test.rb"), :file?
      assert_match(/Widget/, root.join("test/integration/widgets_test.rb").read)
    end
  end
end
