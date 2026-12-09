# frozen_string_literal: true

module Alpha
  # Interface for running an agent turn against a sandbox.
  module Executor
    Result = Data.define(
      :exit_reason,
      :timed_out,
      :wall_ms,
      :tool_calls,
      :prompt_tokens,
      :completion_tokens,
      :log_path,
      :temperature,
      :prefill_tok_s,
      :decode_tok_s,
      :mtp_draft_tokens,
      :mtp_accepted_tokens,
      :mtp_acceptance_rate
    ) do
      def initialize(exit_reason:, timed_out:, wall_ms:, tool_calls:, prompt_tokens:,
                     completion_tokens:, log_path:,
                     temperature: nil, prefill_tok_s: nil, decode_tok_s: nil,
                     mtp_draft_tokens: nil, mtp_accepted_tokens: nil, mtp_acceptance_rate: nil)
        super(
          exit_reason: exit_reason,
          timed_out: timed_out,
          wall_ms: wall_ms,
          tool_calls: tool_calls,
          prompt_tokens: prompt_tokens,
          completion_tokens: completion_tokens,
          log_path: log_path,
          temperature: temperature,
          prefill_tok_s: prefill_tok_s,
          decode_tok_s: decode_tok_s,
          mtp_draft_tokens: mtp_draft_tokens,
          mtp_accepted_tokens: mtp_accepted_tokens,
          mtp_acceptance_rate: mtp_acceptance_rate
        )
      end

      def wall_min
        (wall_ms.to_f / 60_000.0).round(4)
      end
    end

    KNOWN = {
      "pi" => "PiRpc",
      "pi_rpc" => "PiRpc",
      "openai_chat_completions" => "OpenAIChatCompletions",
      "openai" => "OpenAIChatCompletions",
      "stateless" => "OpenAIChatCompletions",
      "nop" => "Nop"
    }.freeze

    @registry = {}

    def self.register(name, klass)
      @registry[name.to_s] = klass
    end

    def self.resolve(type)
      key = type.to_s
      return @registry[key].new if @registry.key?(key)
      return PiRpc.new if key.empty? # default when unset

      case key
      when "openai_chat_completions", "openai", "stateless"
        OpenAIChatCompletions.new
      when "nop"
        Nop.new
      when "pi", "pi_rpc"
        PiRpc.new
      else
        raise ArgumentError,
              "Unknown executor #{type.inspect}. Known: #{(KNOWN.keys + @registry.keys).uniq.sort.join(", ")}"
      end
    end

    def self.default_temperature
      ENV.key?("ALPHA_TEMPERATURE") ? ENV["ALPHA_TEMPERATURE"].to_f : 0.0
    end
  end
end

require_relative "executor/base"
require_relative "executor/pi_rpc"
require_relative "executor/openai_chat_completions"
require_relative "executor/nop"
