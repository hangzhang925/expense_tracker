#!/usr/bin/env ruby
# frozen_string_literal: true

require "shellwords"

APP_ROOT = File.expand_path("..", __dir__)

def run!(*command)
  system(*command, exception: true)
end

Dir.chdir(APP_ROOT) do
  run!("bundle", "exec", "rake", "architecture:generate")

  changed = `git status --porcelain docs/architecture_index.md`.strip
  if changed.empty?
    exec("gh", "pr", "create", *ARGV)
  else
    warn "docs/architecture_index.md changed after regeneration."
    warn "Please review and commit the architecture index before creating a PR."
    exit 1
  end
end
