require "spec_helper"
require "benchmark"

RSpec.describe "Benchmarks: Pure Ruby vs OpenMP" do
  SMALL_SIZE  = 100_000
  MEDIUM_SIZE = 1_000_000
  LARGE_SIZE  = 5_000_000

  let(:small_array)  { (1..SMALL_SIZE).to_a }
  let(:medium_array) { (1..MEDIUM_SIZE).to_a }
  let(:large_array)  { (1..LARGE_SIZE).to_a }

  def report(label, ruby_time, omp_time)
    speedup = ruby_time / omp_time
    puts format(
      "  %-40s  Ruby: %8.4fs  |  OpenMP: %8.4fs  |  Speedup: %.2fx",
      label, ruby_time, omp_time, speedup
    )
  end

  describe "sum" do
    it "matches pure Ruby and benchmarks on #{SMALL_SIZE} elements" do
      ruby_result = nil
      omp_result  = nil

      ruby_time = Benchmark.realtime { ruby_result = small_array.sum.to_f }
      omp_time  = Benchmark.realtime { omp_result  = RubyOpenMP::Parallel.sum(small_array) }

      expect(omp_result).to be_within(1.0).of(ruby_result)
      report("sum (#{SMALL_SIZE})", ruby_time, omp_time)
    end

    it "matches pure Ruby and benchmarks on #{MEDIUM_SIZE} elements" do
      ruby_result = nil
      omp_result  = nil

      ruby_time = Benchmark.realtime { ruby_result = medium_array.sum.to_f }
      omp_time  = Benchmark.realtime { omp_result  = RubyOpenMP::Parallel.sum(medium_array) }

      expect(omp_result).to be_within(1.0).of(ruby_result)
      report("sum (#{MEDIUM_SIZE})", ruby_time, omp_time)
    end

    it "matches pure Ruby and benchmarks on #{LARGE_SIZE} elements" do
      ruby_result = nil
      omp_result  = nil

      ruby_time = Benchmark.realtime { ruby_result = large_array.sum.to_f }
      omp_time  = Benchmark.realtime { omp_result  = RubyOpenMP::Parallel.sum(large_array) }

      expect(omp_result).to be_within(1.0).of(ruby_result)
      report("sum (#{LARGE_SIZE})", ruby_time, omp_time)
    end
  end

  describe "min" do
    it "matches pure Ruby and benchmarks on #{MEDIUM_SIZE} elements" do
      shuffled    = medium_array.shuffle
      ruby_result = nil
      omp_result  = nil

      ruby_time = Benchmark.realtime { ruby_result = shuffled.min.to_f }
      omp_time  = Benchmark.realtime { omp_result  = RubyOpenMP::Parallel.min(shuffled) }

      expect(omp_result).to be_within(0.001).of(ruby_result)
      report("min (#{MEDIUM_SIZE})", ruby_time, omp_time)
    end
  end

  describe "max" do
    it "matches pure Ruby and benchmarks on #{MEDIUM_SIZE} elements" do
      shuffled    = medium_array.shuffle
      ruby_result = nil
      omp_result  = nil

      ruby_time = Benchmark.realtime { ruby_result = shuffled.max.to_f }
      omp_time  = Benchmark.realtime { omp_result  = RubyOpenMP::Parallel.max(shuffled) }

      expect(omp_result).to be_within(0.001).of(ruby_result)
      report("max (#{MEDIUM_SIZE})", ruby_time, omp_time)
    end
  end

  describe "sort" do
    it "matches pure Ruby and benchmarks on #{SMALL_SIZE} elements" do
      shuffled    = small_array.shuffle
      ruby_result = nil
      omp_result  = nil

      ruby_time = Benchmark.realtime { ruby_result = shuffled.sort }
      omp_time  = Benchmark.realtime { omp_result  = RubyOpenMP::Parallel.sort(shuffled) }

      expect(omp_result.map(&:to_i)).to eq(ruby_result)
      report("sort (#{SMALL_SIZE})", ruby_time, omp_time)
    end

    it "matches pure Ruby and benchmarks on #{MEDIUM_SIZE} elements" do
      shuffled    = medium_array.shuffle
      ruby_result = nil
      omp_result  = nil

      ruby_time = Benchmark.realtime { ruby_result = shuffled.sort }
      omp_time  = Benchmark.realtime { omp_result  = RubyOpenMP::Parallel.sort(shuffled) }

      expect(omp_result.map(&:to_i)).to eq(ruby_result)
      report("sort (#{MEDIUM_SIZE})", ruby_time, omp_time)
    end
  end

  describe "compute :square" do
    it "matches pure Ruby and benchmarks on #{MEDIUM_SIZE} elements" do
      ruby_result = nil
      omp_result  = nil

      ruby_time = Benchmark.realtime { ruby_result = medium_array.map { |x| x * x } }
      omp_time  = Benchmark.realtime { omp_result  = RubyOpenMP::Parallel.compute(medium_array, :square) }

      expect(omp_result.first(5).map(&:to_i)).to eq(ruby_result.first(5))
      report("compute :square (#{MEDIUM_SIZE})", ruby_time, omp_time)
    end
  end

  describe "compute :sqrt" do
    it "matches pure Ruby and benchmarks on #{MEDIUM_SIZE} elements" do
      ruby_result = nil
      omp_result  = nil

      ruby_time = Benchmark.realtime { ruby_result = medium_array.map { |x| Math.sqrt(x) } }
      omp_time  = Benchmark.realtime { omp_result  = RubyOpenMP::Parallel.compute(medium_array, :sqrt) }

      expect(omp_result.first(5)).to eq(ruby_result.first(5))
      report("compute :sqrt (#{MEDIUM_SIZE})", ruby_time, omp_time)
    end
  end

  describe "dot_product" do
    it "matches pure Ruby and benchmarks on #{MEDIUM_SIZE} elements" do
      a = medium_array
      b = medium_array.reverse

      ruby_result = nil
      omp_result  = nil

      ruby_time = Benchmark.realtime { ruby_result = a.zip(b).sum { |x, y| x * y }.to_f }
      omp_time  = Benchmark.realtime { omp_result  = RubyOpenMP::Parallel.dot_product(a, b) }

      expect(omp_result).to be_within(1.0).of(ruby_result)
      report("dot_product (#{MEDIUM_SIZE})", ruby_time, omp_time)
    end
  end
end
