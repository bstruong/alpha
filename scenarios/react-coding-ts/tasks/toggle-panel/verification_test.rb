# frozen_string_literal: true

require "minitest/autorun"
require "open3"

class TogglePanelVerification < Minitest::Test
  def test_product_help_panel_toggle
    out, status = Open3.capture2e(
      "npx", "vitest", "run",
      "--config", "vitest.product.config.ts",
      "src/product/toggle-panel.product.test.tsx",
      chdir: Dir.pwd
    )
    assert status.success?, out
  end
end
