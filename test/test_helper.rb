Encoding.default_external = Encoding::UTF_8
Encoding.default_internal = Encoding::UTF_8

require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "jekyll-toc-generator"

module TocTestHelpers
  # Converts Markdown with Jekyll's own converter, so heading ids are the
  # ones kramdown really produces.
  def render_markdown(markdown)
    @converter_site ||= Jekyll::Site.new(
      Jekyll.configuration("source" => Dir.mktmpdir, "destination" => Dir.mktmpdir, "quiet" => true)
    )
    @converter_site.find_converter_instance(Jekyll::Converters::Markdown).convert(markdown)
  end

  # Builds a throwaway site and returns the destination directory.
  # files: { "relative/path" => "contents" }
  def build_site(files, config = {})
    source = Dir.mktmpdir("toc-src")
    dest = Dir.mktmpdir("toc-dest")
    files.each do |path, body|
      full = File.join(source, path)
      FileUtils.mkdir_p(File.dirname(full))
      File.write(full, body)
    end
    conf = Jekyll.configuration(
      { "source" => source, "destination" => dest, "quiet" => true,
        "plugins" => [], "future" => true }.merge(config)
    )
    Jekyll::Site.new(conf).process
    dest
  end

  def nav_of(html)
    html[%r{<nav class="toc".*?</nav>}m]
  end

  def hrefs(nav)
    nav.scan(/href="#([^"]*)"/).flatten
  end
end
