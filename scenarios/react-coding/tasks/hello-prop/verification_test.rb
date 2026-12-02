# frozen_string_literal: true

require "minitest/autorun"
require "open3"

class HelloPropVerification < Minitest::Test
  def test_product_hello_prop_renders_name
    out, status = Open3.capture2e(
      "npx", "vitest", "run",
      "--config", "vitest.product.config.js",
      "src/product/hello-prop.product.test.jsx",
      chdir: Dir.pwd
    )
    assert status.success?, out
  end
end
