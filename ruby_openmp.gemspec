require_relative "lib/ruby_openmp/version"

Gem::Specification.new do |spec|
  spec.name          = "ruby_openmp"
  spec.version       = RubyOpenMP::VERSION
  spec.authors       = ["Dhanushka"]
  spec.summary       = "OpenMP parallel computing for Ruby and Rails"
  spec.description   = "A Ruby gem providing OpenMP-based parallel computing primitives. " \
                        "Execute parallel reductions, sorting, element-wise math, and " \
                        "dot products using real multi-core parallelism from Ruby/Rails."
  spec.homepage      = "https://github.com/DhanushkaRoshan/ruby_openmp"
  spec.license       = "MIT"

  spec.required_ruby_version = ">= 3.0.0"

  spec.files         = Dir["lib/**/*.rb", "ext/**/*.{c,h,rb}", "LICENSE", "README.md"]
  spec.extensions    = ["ext/ruby_openmp/extconf.rb"]
  spec.require_paths = ["lib"]

  spec.add_development_dependency "bundler",        "~> 2.0"
  spec.add_development_dependency "rake",           "~> 13.0"
  spec.add_development_dependency "rake-compiler",  "~> 1.2"
  spec.add_development_dependency "rspec",          "~> 3.12"
end
