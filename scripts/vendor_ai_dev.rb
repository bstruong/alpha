#!/usr/bin/env ruby
# frozen_string_literal: true

# Vendor a markdown/bin slice into a library and write skills/.ai-dev-pin.json.
# Does not copy lib/ yet (bin/ai-dev falls back to alpha skill until a lib vendor phase).
require "digest"
require "fileutils"
require "json"
require "pathname"

repo = Pathname(__dir__).parent
src = repo.join("skills/rails-react-skill")
app = Pathname(ARGV.fetch(0)).expand_path
slice = ARGV[1] ? ARGV[1].split(",") : %w[SKILL.md]
dest = app.join("skills/rails-react-skill")
files = {}
slice.each do |rel|
  from = src.join(rel)
  abort "missing #{from}" unless from.file?

  to = dest.join(rel)
  FileUtils.mkdir_p(to.dirname)
  FileUtils.cp(from, to)
  files["skills/rails-react-skill/#{rel}"] = Digest::SHA256.hexdigest(to.binread)
end
app.join("skills").mkpath
pin = { "files" => files.keys, "hashes" => files, "source" => "skills/rails-react-skill" }
app.join("skills/.ai-dev-pin.json").write("#{JSON.pretty_generate(pin)}\n")
puts "pinned #{files.size} -> #{app}"
