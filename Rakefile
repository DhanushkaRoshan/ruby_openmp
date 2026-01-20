require "rake/extensiontask"
require "rspec/core/rake_task"

Rake::ExtensionTask.new("ruby_openmp") do |ext|
  ext.lib_dir = "lib/ruby_openmp"
end

RSpec::Core::RakeTask.new(:spec)

task default: [:compile, :spec]
