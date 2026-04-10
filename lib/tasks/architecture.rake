namespace :architecture do
  desc "Generate docs/architecture_index.md"
  task :generate do
    ruby "script/generate_architecture_index.rb"
  end

  desc "Fail if docs/architecture_index.md is stale"
  task :check do
    ruby "script/generate_architecture_index.rb", "--check"
  end
end
