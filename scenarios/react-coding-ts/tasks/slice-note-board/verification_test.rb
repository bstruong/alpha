# frozen_string_literal: true

require "minitest/autorun"
require "open3"

class SliceNoteBoardVerification < Minitest::Test
  def test_product_note_board_slice
    out, status = Open3.capture2e(
      "npx", "vitest", "run",
      "--config", "vitest.product.config.ts",
      "src/product/slice-note-board.product.test.tsx",
      chdir: Dir.pwd
    )
    assert status.success?, out
  end
end
