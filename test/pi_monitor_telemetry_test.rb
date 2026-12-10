# frozen_string_literal: true

require "test_helper"
require "json"
require "open3"
require "rbconfig"

class PiMonitorTelemetryTest < AlphaTest
  test "read_telemetry parses JSON telemetry file accurately" do
    executor = Alpha::Executor::PiRpc.new
    temp_dir = Dir.mktmpdir("alpha-telemetry-test")
    telemetry_file = File.join(temp_dir, "telemetry.json")
    log_file = File.join(temp_dir, "agent.log")

    File.write(telemetry_file, JSON.pretty_generate({
      "tool_calls" => 12,
      "prompt_tokens" => 3500,
      "completion_tokens" => 420,
      "mtp_draft_tokens" => 32,
      "mtp_accepted_tokens" => 28,
      "mtp_acceptance_rate" => 0.875,
      "decode_tok_s" => 20.0
    }))

    data = executor.send(:read_telemetry, telemetry_file, log_file)
    assert_equal 12, data["tool_calls"]
    assert_equal 3500, data["prompt_tokens"]
    assert_equal 420, data["completion_tokens"]
    assert_equal 32, data["mtp_draft_tokens"]
    assert_in_delta 0.875, data["mtp_acceptance_rate"], 0.001
  ensure
    FileUtils.rm_rf(temp_dir) if temp_dir
  end

  test "read_telemetry parses fallback agent log when telemetry file missing" do
    executor = Alpha::Executor::PiRpc.new
    temp_dir = Dir.mktmpdir("alpha-telemetry-test")
    log_file = File.join(temp_dir, "agent.log")

    File.write(log_file, <<~LOG)
      [Qwen-35B] 🛠️ Executing: read app/models/user.rb
      [Qwen-35B] 🛠️ Executing: edit app/models/user.rb
      {"prompt_tokens": 1500, "completion_tokens": 120}
    LOG

    data = executor.send(:read_telemetry, File.join(temp_dir, "missing.json"), log_file)
    assert_equal 2, data["tool_calls"]
    assert_equal 1500, data["prompt_tokens"]
    assert_equal 120, data["completion_tokens"]
  ensure
    FileUtils.rm_rf(temp_dir) if temp_dir
  end

  test "pi_monitor records MTP from llama.cpp timings fixture" do
    monitor = File.expand_path("../lib/alpha/executor/pi_monitor.rb", __dir__)
    temp_dir = Dir.mktmpdir("alpha-pi-mtp-")
    log = File.join(temp_dir, "agent.log")
    tel = File.join(temp_dir, "telemetry.json")
    emit = File.join(temp_dir, "emit.rb")
    File.write(emit, <<~'RUBY')
      require "json"
      puts JSON.generate({"type"=>"message_end","message"=>{
        "role"=>"assistant","usage"=>{"input"=>10,"output"=>4},
        "timings"=>{"prompt_per_second"=>100.0,"predicted_per_second"=>20.0,
                    "draft_n"=>32,"draft_n_accepted"=>28}}})
    RUBY
    out, st = Open3.capture2e(RbConfig.ruby, monitor, "--log-file", log,
                              "--telemetry-file", tel, "--cmd", "#{RbConfig.ruby} #{emit}")
    assert st.success?, out
    data = JSON.parse(File.read(tel))
    assert_equal 32, data["mtp_draft_tokens"]
    assert_equal 28, data["mtp_accepted_tokens"]
    assert_in_delta 0.875, data["mtp_acceptance_rate"], 0.001
    assert_in_delta 20.0, data["decode_tok_s"], 0.001
  ensure
    FileUtils.rm_rf(temp_dir) if temp_dir
  end

  test "postinstall captures timings on openai-completions fixtures" do
    script = File.expand_path("../harness/pi/bin/apply-fallback-tool-parser.js", __dir__)
    temp_dir = Dir.mktmpdir("alpha-timings-patch-")
    src = File.join(temp_dir, "src.js")
    File.write(src, "if (chunk.usage) {\n                    output.usage = parseChunkUsage(chunk.usage, model);\n                }\n                const choice = Array.isArray(chunk.choices) ? chunk.choices[0] : undefined;")
    mini = File.join(temp_dir, "mini.js")
    File.write(mini, "chunk.usage&&(output.usage=parseChunkUsage(chunk.usage,model));let choice=x")
    stub = File.join(temp_dir, "patch.js")
    File.write(stub, File.read(script).sub(/const targetFiles = \[[^\]]+\];/m,
                                           "const targetFiles = [#{src.dump}, #{mini.dump}];"))
    out, st = Open3.capture2e("node", stub)
    assert st.success?, out
    assert_includes File.read(src), "output.timings = chunk.timings"
    assert_includes File.read(mini), "output.timings=chunk.timings"
  ensure
    FileUtils.rm_rf(temp_dir) if temp_dir
  end
end
