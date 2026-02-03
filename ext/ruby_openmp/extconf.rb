require "mkmf"

if RUBY_PLATFORM =~ /darwin/
  libomp = `brew --prefix libomp 2>/dev/null`.strip
  gcc    = Dir.glob("/opt/homebrew/opt/gcc/bin/gcc-*")
              .reject { |p| p =~ /(ar|nm|ranlib)/ }
              .sort.last

  if !libomp.empty? && File.directory?(libomp)
    $CFLAGS  << " -Xpreprocessor -fopenmp -I#{libomp}/include"
    $LDFLAGS << " -L#{libomp}/lib -lomp"
  elsif gcc
    RbConfig::MAKEFILE_CONFIG["CC"] = gcc
    $CFLAGS  << " -fopenmp"
    $LDFLAGS << " -fopenmp"
  else
    abort "OpenMP not found. Run: brew install libomp"
  end
elsif have_library("gomp") || have_library("omp")
  $CFLAGS  << " -fopenmp"
  $LDFLAGS << " -fopenmp"
else
  abort "OpenMP not found. Install libgomp or libomp for your platform."
end

create_makefile("ruby_openmp/ruby_openmp")
