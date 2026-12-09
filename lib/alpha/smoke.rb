# frozen_string_literal: true

require "json"
require "uri"
require_relative "http"
require_relative "engine/flag_check"

module Alpha
  # Workstation diagnostic against a live OpenAI-compatible server.
  # Not a graded runner. Cloud CI should use mocks only.
  class Smoke
    Result = Data.define(
      :ok, :model_id, :temperature, :wall_ms, :wall_min,
      :prefill_tok_s, :decode_tok_s,
      :mtp_draft_tokens, :mtp_accepted_tokens, :mtp_acceptance_rate,
      :flags_ok, :flag_missing, :detail
    )

    def self.run(model_id: "qwen4", temperature: 0.0, base_url: nil, preset_args: [],
                 help_text: nil, skip_flag_check: false)
      base = (base_url || Alpha.config.default_base_url).to_s.chomp("/")
      temp = temperature.to_f
      flag_res = if skip_flag_check
        Alpha::Engine::FlagCheck::Result.new(ok: true, missing: [], help_text: help_text.to_s)
      else
        Alpha::Engine::FlagCheck.verify(preset_args, help: help_text)
      end

      models_uri = URI.parse("#{base}/models")
      models_res = Alpha::Http.start(models_uri, open_timeout: 3, read_timeout: 10) do |http|
        http.request(Net::HTTP::Get.new(models_uri))
      end
      unless models_res.is_a?(Net::HTTPSuccess)
        return failure(
          model_id: model_id, temperature: temp, flags_ok: flag_res.ok,
          flag_missing: flag_res.missing,
          detail: "GET /models failed: HTTP #{models_res.code}"
        )
      end

      payload = {
        "model" => model_id,
        "messages" => [{ "role" => "user", "content" => "Reply with the single word: pong" }],
        "temperature" => temp,
        "max_tokens" => 8
      }
      chat_uri = URI.parse("#{base}/chat/completions")
      req = Net::HTTP::Post.new(chat_uri)
      req["Content-Type"] = "application/json"
      req["Authorization"] = "Bearer #{ENV.fetch("OPENAI_API_KEY", "ignored")}"
      req.body = JSON.generate(payload)

      started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      chat_res = Alpha::Http.start(chat_uri, open_timeout: 5, read_timeout: 120) do |http|
        http.request(req)
      end
      wall_ms = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - started) * 1000).round

      unless chat_res.is_a?(Net::HTTPSuccess)
        return failure(
          model_id: model_id, temperature: temp, wall_ms: wall_ms, flags_ok: flag_res.ok,
          flag_missing: flag_res.missing,
          detail: "POST /chat/completions failed: HTTP #{chat_res.code}"
        )
      end

      body = JSON.parse(chat_res.body) rescue {}
      perf = Timings.from_response(body)
      ok = flag_res.ok
      Result.new(
        ok: ok,
        model_id: model_id,
        temperature: temp,
        wall_ms: wall_ms,
        wall_min: (wall_ms / 60_000.0).round(4),
        prefill_tok_s: perf[:prefill_tok_s],
        decode_tok_s: perf[:decode_tok_s],
        mtp_draft_tokens: perf[:mtp_draft_tokens],
        mtp_accepted_tokens: perf[:mtp_accepted_tokens],
        mtp_acceptance_rate: perf[:mtp_acceptance_rate],
        flags_ok: flag_res.ok,
        flag_missing: flag_res.missing,
        detail: ok ? "ok" : "flag check failed: #{flag_res.missing.join(", ")}"
      )
    rescue StandardError => e
      failure(
        model_id: model_id, temperature: temp, flags_ok: false, flag_missing: [],
        detail: "error: #{e.message}"
      )
    end

    def self.failure(model_id:, temperature:, detail:, flags_ok: false, flag_missing: [], wall_ms: 0)
      Result.new(
        ok: false,
        model_id: model_id,
        temperature: temperature,
        wall_ms: wall_ms,
        wall_min: (wall_ms / 60_000.0).round(4),
        prefill_tok_s: nil,
        decode_tok_s: nil,
        mtp_draft_tokens: nil,
        mtp_accepted_tokens: nil,
        mtp_acceptance_rate: nil,
        flags_ok: flags_ok,
        flag_missing: flag_missing,
        detail: detail
      )
    end
    private_class_method :failure

    # Parse llama-server timing / speculative fields when present.
    module Timings
      module_function

      def from_response(body)
        timings = body.is_a?(Hash) ? (body["timings"] || {}) : {}
        draft = first_number(timings, body, %w[draft_n draft_tokens speculative_draft_tokens n_draft])
        accepted = first_number(timings, body, %w[draft_n_accepted draft_accepted accepted_tokens n_accepted])
        rate = if draft && draft.positive? && accepted
          (accepted.to_f / draft).round(4)
        else
          first_number(timings, body, %w[acceptance_rate draft_acceptance])
        end

        {
          prefill_tok_s: first_number(timings, body, %w[prompt_per_second prefill_per_second prompt_tok_s]),
          decode_tok_s: first_number(timings, body, %w[predicted_per_second decode_per_second predicted_tok_s]),
          mtp_draft_tokens: draft&.to_i,
          mtp_accepted_tokens: accepted&.to_i,
          mtp_acceptance_rate: rate
        }
      end

      def first_number(*hashes_and_keys)
        *hashes, keys = hashes_and_keys
        keys.each do |key|
          hashes.each do |h|
            next unless h.is_a?(Hash)
            v = h[key]
            return v.to_f if v.is_a?(Numeric) || (v.is_a?(String) && v.strip.match?(/\A-?\d+(\.\d+)?\z/))
          end
        end
        nil
      end
    end
  end
end
