require "spec_helper"

RSpec.describe RubyOpenMP do
  describe ".max_threads" do
    it "returns a positive integer" do
      expect(RubyOpenMP.max_threads).to be_a(Integer)
      expect(RubyOpenMP.max_threads).to be >= 1
    end
  end

  describe ".threads=" do
    it "sets the thread count" do
      original = RubyOpenMP.max_threads
      RubyOpenMP.threads = 2
      expect(RubyOpenMP.max_threads).to eq(2)
      RubyOpenMP.threads = original
    end

    it "raises on invalid thread count" do
      expect { RubyOpenMP.threads = 0 }.to raise_error(ArgumentError)
      expect { RubyOpenMP.threads = -1 }.to raise_error(ArgumentError)
    end
  end

  describe ".num_procs" do
    it "returns the number of available processors" do
      expect(RubyOpenMP.num_procs).to be_a(Integer)
      expect(RubyOpenMP.num_procs).to be >= 1
    end
  end

  describe ".thread_info" do
    it "returns a hash with all runtime keys" do
      info = RubyOpenMP.thread_info
      expect(info).to be_a(Hash)
      expect(info.keys).to contain_exactly(:max_threads, :num_procs, :dynamic, :nested)
    end
  end
end

RSpec.describe RubyOpenMP::Parallel do
  describe ".sum" do
    it "sums integers" do
      expect(RubyOpenMP::Parallel.sum([1, 2, 3, 4, 5])).to be_within(0.001).of(15.0)
    end

    it "sums floats" do
      expect(RubyOpenMP::Parallel.sum([1.5, 2.5, 3.0])).to be_within(0.001).of(7.0)
    end

    it "returns 0.0 for an empty array" do
      expect(RubyOpenMP::Parallel.sum([])).to be_within(0.001).of(0.0)
    end

    it "handles negative numbers" do
      expect(RubyOpenMP::Parallel.sum([-1, -2, 3, 4])).to be_within(0.001).of(4.0)
    end

    it "produces correct results on a large array" do
      input    = (1..100_000).to_a
      expected = input.sum.to_f
      expect(RubyOpenMP::Parallel.sum(input)).to be_within(0.1).of(expected)
    end

    it "accepts a threads keyword" do
      expect(RubyOpenMP::Parallel.sum([10, 20, 30], threads: 2)).to be_within(0.001).of(60.0)
    end
  end

  describe ".min" do
    it "finds the minimum value" do
      expect(RubyOpenMP::Parallel.min([5, 3, 8, 1, 9])).to be_within(0.001).of(1.0)
    end

    it "returns nil for an empty array" do
      expect(RubyOpenMP::Parallel.min([])).to be_nil
    end

    it "handles a single element" do
      expect(RubyOpenMP::Parallel.min([42])).to be_within(0.001).of(42.0)
    end

    it "handles negative numbers" do
      expect(RubyOpenMP::Parallel.min([5, -3, 8, -10, 2])).to be_within(0.001).of(-10.0)
    end
  end

  describe ".max" do
    it "finds the maximum value" do
      expect(RubyOpenMP::Parallel.max([5, 3, 8, 1, 9])).to be_within(0.001).of(9.0)
    end

    it "returns nil for an empty array" do
      expect(RubyOpenMP::Parallel.max([])).to be_nil
    end

    it "handles all-negative numbers" do
      expect(RubyOpenMP::Parallel.max([-5, -3, -8, -1, -9])).to be_within(0.001).of(-1.0)
    end
  end

  describe ".sort" do
    it "sorts an array of numbers" do
      result = RubyOpenMP::Parallel.sort([5, 3, 8, 1, 9, 2, 7, 4, 6])
      expect(result.map(&:to_i)).to eq([1, 2, 3, 4, 5, 6, 7, 8, 9])
    end

    it "returns an empty array for empty input" do
      expect(RubyOpenMP::Parallel.sort([])).to eq([])
    end

    it "handles a single element" do
      result = RubyOpenMP::Parallel.sort([42])
      expect(result.length).to eq(1)
      expect(result[0]).to be_within(0.001).of(42.0)
    end

    it "handles already-sorted input" do
      result = RubyOpenMP::Parallel.sort([1, 2, 3, 4, 5])
      expect(result.map(&:to_i)).to eq([1, 2, 3, 4, 5])
    end

    it "handles duplicate values" do
      input  = [3, 1, 4, 1, 5, 9, 2, 6, 5, 3, 5]
      result = RubyOpenMP::Parallel.sort(input)
      expect(result.map(&:to_i)).to eq(input.sort)
    end

    it "does not modify the original array" do
      input    = [5, 3, 1, 4, 2]
      original = input.dup
      RubyOpenMP::Parallel.sort(input)
      expect(input).to eq(original)
    end
  end

  describe ".compute" do
    it "squares each element" do
      expect(RubyOpenMP::Parallel.compute([1, 2, 3, 4], :square).map(&:to_i))
        .to eq([1, 4, 9, 16])
    end

    it "takes the square root of each element" do
      expect(RubyOpenMP::Parallel.compute([4, 9, 16, 25], :sqrt))
        .to eq([2.0, 3.0, 4.0, 5.0])
    end

    it "doubles each element" do
      expect(RubyOpenMP::Parallel.compute([1, 2, 3], :double))
        .to eq([2.0, 4.0, 6.0])
    end

    it "negates each element" do
      expect(RubyOpenMP::Parallel.compute([1, -2, 3], :negate))
        .to eq([-1.0, 2.0, -3.0])
    end

    it "takes the absolute value of each element" do
      expect(RubyOpenMP::Parallel.compute([-1, 2, -3, 4], :abs))
        .to eq([1.0, 2.0, 3.0, 4.0])
    end

    it "returns an empty array for empty input" do
      expect(RubyOpenMP::Parallel.compute([], :square)).to eq([])
    end

    it "raises ArgumentError for an unknown operation" do
      expect { RubyOpenMP::Parallel.compute([1, 2], :unknown) }
        .to raise_error(ArgumentError)
    end

    it "handles a large array correctly" do
      input  = (1..10_000).to_a
      result = RubyOpenMP::Parallel.compute(input, :square)
      expect(result.map(&:to_i)).to eq(input.map { |x| x * x })
    end
  end

  describe ".dot_product" do
    it "computes the dot product of two arrays" do
      expect(RubyOpenMP::Parallel.dot_product([1, 2, 3], [4, 5, 6]))
        .to be_within(0.001).of(32.0)
    end

    it "returns 0.0 for two empty arrays" do
      expect(RubyOpenMP::Parallel.dot_product([], []))
        .to be_within(0.001).of(0.0)
    end

    it "raises ArgumentError when arrays differ in length" do
      expect { RubyOpenMP::Parallel.dot_product([1, 2], [1]) }
        .to raise_error(ArgumentError)
    end

    it "handles negative numbers" do
      expect(RubyOpenMP::Parallel.dot_product([-1, 2, -3], [4, -5, 6]))
        .to be_within(0.001).of(-32.0)
    end

    it "handles a large array correctly" do
      a        = (1..10_000).to_a
      b        = (1..10_000).to_a
      expected = a.zip(b).sum { |x, y| x * y }.to_f
      expect(RubyOpenMP::Parallel.dot_product(a, b)).to be_within(1.0).of(expected)
    end
  end
end
