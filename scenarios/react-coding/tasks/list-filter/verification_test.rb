# frozen_string_literal: true

require "minitest/autorun"
require "open3"

class ListFilterVerification < Minitest::Test
  def test_product_catalog_list_filter
    out, status = Open3.capture2e(
      "npx", "vitest", "run",
      "--config", "vitest.product.config.js",
      "src/product/list-filter.product.test.jsx",
      chdir: Dir.pwd
    )
    assert status.success?, out
  end
end
