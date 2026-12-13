# Replace the full-suite coverage threshold with provenance for the focused test.
require "digest"
require "minitest"

# Commitkin installs into a unique temporary directory per attempt. Keep the
# gem version, filenames, line numbers and every frame for comparing retries.
class ReplayBacktrace < Minitest::BacktraceFilter
  def filter(trace)
    super.map { |frame| frame.to_s.sub(%r{\A/tmp/commitkin-gem-[^/]+/gems/}, "") }
  end
end
Minitest.backtrace_filter = ReplayBacktrace.new

at_exit do
  spec = Gem.loaded_specs.fetch("rdoc")
  source, line = RDoc::Markup::ToHtml.instance_method(:initialize).source_location
  root = File.realpath(spec.full_gem_path)
  abort "Unexpected RDoc" unless !spec.default_gem? && RDoc::VERSION == spec.version.to_s &&
    File.realpath(source) == "#{root}/lib/rdoc/markup/to_html.rb"
  files = $LOADED_FEATURES.grep(%r{/lib/rdoc(?:\.rb|/.*\.rb)\z})
  abort "Mixed RDoc sources" unless files.any? && files.all? { |path| File.realpath(path).start_with?("#{root}/lib/") }
  puts RUBY_DESCRIPTION
  puts "Bundler #{Bundler::VERSION}, #{spec.full_name}, default=#{spec.default_gem?}, #{files.size} RDoc files under #{root}"
  puts "ToHtml#initialize #{source}:#{line} sha256=#{Digest::SHA256.file(source)}"
  puts "Bundle: #{Bundler.load.specs.map(&:full_name).sort.join(' ')}"
end
