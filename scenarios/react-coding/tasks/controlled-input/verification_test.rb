# frozen_string_literal: true

require "minitest/autorun"
require "open3"

class ControlledInputVerification < Minitest::Test
  def test_product_controlled_search_box
    out, status = Open3.capture2e(
      "npx", "vitest", "run",
      "--config", "vitest.product.config.js",
      "src/product/controlled-input.product.test.jsx",
      chdir: Dir.pwd
    )
    assert status.success?, out
  end
end
