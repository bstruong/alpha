# frozen_string_literal: true

require "test_helper"
require "fileutils"

class AiDevCampaignArmTest < AlphaTest
  test "ALPHA_AI_DEV=0 strips vendored ai-dev from sandbox copy" do
    lib = Dir.mktmpdir("alpha-aidev-lib-")
    begin
      FileUtils.mkdir_p(File.join(lib, "bin"))
      FileUtils.mkdir_p(File.join(lib, "skills", "rails-react-skill"))
      File.write(File.join(lib, "bin", "ai-dev"), "#!/usr/bin/env ruby\n")
      File.write(File.join(lib, "skills", ".ai-dev-pin.json"), "{}\n")
      File.write(File.join(lib, "skills", "rails-react-skill", "SKILL.md"), "x\n")
      File.write(File.join(lib, "README.md"), "keep\n")

      dest = File.join(Dir.mktmpdir("alpha-aidev-dst-"), "app")
      ENV["ALPHA_AI_DEV"] = "0"
      Alpha::Sandbox.copy_tree(lib, dest)
      Alpha::Sandbox.send(:strip_optional_ai_dev!, dest)

      refute File.exist?(File.join(dest, "bin", "ai-dev"))
      refute File.exist?(File.join(dest, "skills", "rails-react-skill", "SKILL.md"))
      refute File.exist?(File.join(dest, "skills", ".ai-dev-pin.json"))
      assert File.exist?(File.join(dest, "README.md"))
    ensure
      ENV.delete("ALPHA_AI_DEV")
      FileUtils.rm_rf(lib)
    end
  end

  test "unset ALPHA_AI_DEV leaves vendored ai-dev in place" do
    lib = Dir.mktmpdir("alpha-aidev-lib-")
    begin
      FileUtils.mkdir_p(File.join(lib, "bin"))
      File.write(File.join(lib, "bin", "ai-dev"), "#!/usr/bin/env ruby\n")
      dest = File.join(Dir.mktmpdir("alpha-aidev-dst-"), "app")
      ENV.delete("ALPHA_AI_DEV")
      Alpha::Sandbox.copy_tree(lib, dest)
      Alpha::Sandbox.send(:strip_optional_ai_dev!, dest)
      assert File.exist?(File.join(dest, "bin", "ai-dev"))
    ensure
      FileUtils.rm_rf(lib)
    end
  end
end
