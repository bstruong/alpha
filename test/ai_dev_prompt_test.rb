# frozen_string_literal: true

require "minitest/autorun"

class AiDevPromptTest < Minitest::Test
  def test_system_md_keeps_plan_first_and_mentions_ai_dev
    text = File.read(File.expand_path("../harness/pi/SYSTEM.md", __dir__))
    assert_match(/Plan-first/i, text)
    assert_match(%r{\./bin/ai-dev}, text)
    assert_match(/contracts\/\*\.json/, text)
    assert_match(/optional/i, text)
    assert_match(/read.*write.*edit.*bash/i, text)
  end

  def test_local_agent_prompt_mentions_ai_dev
    text = File.read(File.expand_path("../prompts/local_agent_system_prompt.md", __dir__))
    assert_match(/Plan-first/i, text)
    assert_match(%r{\./bin/ai-dev}, text)
    assert_match(/contracts\/\*\.json/, text)
  end
end
