# frozen_string_literal: true

require "open3"

module Alpha
  module Engine
    # Fail-loud checks that llama-server --help documents flags a preset emits.
    # Never silently drops UNVERIFIED flags (TurboQuant turbo*, --spec-draft-n-max).
    class FlagCheck
      ALWAYS_TOKENS = [
        ["--cpu-moe", "--cpu-moe / -cmoe"],
        ["--ubatch-size", "--ubatch-size / -ub"],
        ["--cache-reuse", "--cache-reuse"],
        ["--load-mode", "--load-mode"]
      ].freeze

      TURBO = %w[turbo2 turbo3 turbo4].freeze

      Result = Data.define(:ok, :missing, :help_text, :binary) do
        def initialize(ok:, missing: [], help_text: "", binary: "llama-server")
          super(ok: ok, missing: Array(missing), help_text: help_text.to_s, binary: binary.to_s)
        end
      end

      def self.llama_server_bin
        ENV.fetch("LLAMA_SERVER_BIN", "llama-server")
      end

      def self.help_text(binary = llama_server_bin)
        out, status = Open3.capture2e(binary, "--help")
        return out if status.success? || !out.to_s.strip.empty?

        out2, = Open3.capture2e(binary, "-h")
        out2
      rescue Errno::ENOENT
        ""
      end

      # args: flattened CLI argv from ini2args (array of strings)
      def self.verify(args, help: nil, binary: llama_server_bin)
        text = help.nil? ? help_text(binary) : help.to_s
        missing = []
        if text.strip.empty?
          return Result.new(
            ok: false,
            missing: ["(no --help output from #{binary})"],
            help_text: text,
            binary: binary
          )
        end

        ALWAYS_TOKENS.each do |token, label|
          missing << label unless text.include?(token)
        end

        argv = Array(args).map(&:to_s)
        if argv.include?("--spec-type")
          missing << "--spec-type" unless text.include?("--spec-type")
        end
        if argv.include?("--spec-draft-n-max")
          # UNVERIFIED vs pinned llama.cpp-cuda b10631
          missing << "--spec-draft-n-max (UNVERIFIED vs pinned b10631)" unless text.include?("--spec-draft-n-max")
        end

        argv.each_with_index do |flag, idx|
          next unless flag == "--cache-type-k" || flag == "--cache-type-v"

          ctype = argv[idx + 1].to_s
          next unless TURBO.include?(ctype)

          # UNVERIFIED vs pinned b10631
          label = "TurboQuant cache type #{ctype} (UNVERIFIED vs pinned b10631)"
          missing << label unless text.include?(ctype)
        end

        Result.new(ok: missing.empty?, missing: missing.uniq, help_text: text, binary: binary)
      end

      def self.verify!(args, help: nil, binary: llama_server_bin)
        res = verify(args, help: help, binary: binary)
        return res if res.ok

        raise UnavailableError,
              "llama-server help is missing required flag(s): #{res.missing.join(", ")}. " \
              "Refusing to drop them silently. Point LLAMA_SERVER_BIN at a build that documents them."
      end

      class UnavailableError < StandardError; end
    end
  end
end
