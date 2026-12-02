# frozen_string_literal: true

require "minitest/autorun"
require "open3"

class FormSubmitStateVerification < Minitest::Test
  def test_product_note_form_validation
    out, status = Open3.capture2e(
      "npx", "vitest", "run",
      "--config", "vitest.product.config.ts",
      "src/product/form-submit-state.product.test.tsx",
      chdir: Dir.pwd
    )
    assert status.success?, out
  end
end
