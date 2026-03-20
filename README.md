# RubyOpenMP

Multi-core parallel array operations for Ruby and Rails, powered by OpenMP through a C extension.

Numeric operations release Ruby's GVL and run across all CPU cores.

## Requirements

- Ruby >= 3.0
- OpenMP: `brew install libomp` (macOS) or `sudo apt install build-essential libgomp1` (Ubuntu)

## Installation

```ruby
gem "ruby_openmp"
```

## Usage

```ruby
require "ruby_openmp"

RubyOpenMP::Parallel.sum([1, 2, 3, 4, 5])              # => 15.0
RubyOpenMP::Parallel.min([5, -3, 8, 1])                 # => -3.0
RubyOpenMP::Parallel.max([5, -3, 8, 1])                 # => 8.0
RubyOpenMP::Parallel.sort([9, 1, 5, 3, 7])              # => [1.0, 3.0, 5.0, 7.0, 9.0]
RubyOpenMP::Parallel.dot_product([1, 2, 3], [4, 5, 6])  # => 32.0
RubyOpenMP::Parallel.compute([4, 9, 16], :sqrt)         # => [2.0, 3.0, 4.0]

RubyOpenMP.threads = 4      # set thread count
RubyOpenMP.num_procs        # => 8
```

`compute` supports `:square`, `:sqrt`, `:double`, `:negate` and `:abs`.

## Benchmarks

1,000,000 elements on an Apple M1 Pro (8 cores):

| Operation | Pure Ruby | OpenMP | Speedup |
|-----------|-----------|--------|---------|
| sum | 0.0138s | 0.0046s | 3.0x |
| sort | 0.1211s | 0.0352s | 3.4x |
| compute :square | 0.0427s | 0.0085s | 5.0x |
| compute :sqrt | 0.0583s | 0.0090s | 6.5x |
| dot_product | 0.1032s | 0.0074s | 13.9x |

Run them with `bundle exec rspec spec/benchmark_spec.rb`.

## Development

```bash
bundle install
bundle exec rake    # compile and run tests
```

## License

MIT
