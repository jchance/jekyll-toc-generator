require_relative "test_helper"

# Builds real Jekyll sites (no network) to exercise the hook wiring.
class IntegrationTest < Minitest::Test
  include TocTestHelpers

  LAYOUT = <<~HTML
    <html><body>
    <header><h2>Site</h2></header>
    <main>{{ content }}</main>
    <footer><h2>Companies</h2><h2>More</h2></footer>
    </body></html>
  HTML

  BODY = "## Alpha\n\ntext\n\n### Alpha one\n\n## Beta\n\ntext\n"

  def site_files(extra = {})
    {
      "_layouts/default.html" => LAYOUT,
      "_posts/2026-01-01-hello.md" => "---\nlayout: default\ntoc: true\n---\n#{BODY}",
      "page.md" => "---\nlayout: default\ntoc: true\n---\n#{BODY}",
      "notoc.md" => "---\nlayout: default\n---\n#{BODY}",
      "_config.yml" => "",
    }.merge(extra)
  end

  def setup
    @dest = build_site(site_files, "plugins" => [], "collections" => { "recipes" => { "output" => true } })
  end

  def read(path)
    File.read(File.join(@dest, path))
  end

  def test_layout_headings_are_not_listed
    html = read("page.html")
    nav = nav_of(html)
    refute_nil nav
    assert_equal %w[alpha alpha-one beta], hrefs(nav)
    refute_includes nav, "Site"
    refute_includes nav, "Companies"
    refute_includes nav, "More"
  end

  def test_toc_is_inside_the_content_not_layout_chrome
    html = read("page.html")
    assert html.index("<main>") < html.index("<nav class=\"toc\"")
    assert html.index("</nav>") < html.index("</main>")
    assert html.index("<nav class=\"toc\"") < html.index('<h2 id="alpha"')
  end

  def test_post_gets_exactly_one_toc
    html = read("2026/01/01/hello.html")
    assert_equal 1, html.scan('<nav class="toc"').size
    assert_equal %w[alpha alpha-one beta], hrefs(nav_of(html))
  end

  def test_pages_without_toc_flag_are_untouched
    refute_includes read("notoc.html"), "<nav"
  end

  def test_custom_collection_document_gets_one_toc
    dest = build_site(
      site_files("_recipes/soup.md" => "---\nlayout: default\ntoc: true\n---\n#{BODY}"),
      "collections" => { "recipes" => { "output" => true } }
    )
    html = File.read(File.join(dest, "recipes/soup.html"))
    assert_equal 1, html.scan('<nav class="toc"').size
  end

  def test_config_is_applied
    dest = build_site(site_files("_config.yml" => "toc:\n  title: Contents\n  title_tag: p\n"),
                      "toc" => { "title" => "Contents", "title_tag" => "p" })
    nav = nav_of(File.read(File.join(dest, "page.html")))
    assert_includes nav, '<p class="toc__title" id="toc-title">Contents</p>'
  end

  def test_excerpts_do_not_get_a_toc
    files = site_files("index.md" => "---\nlayout: default\n---\n{% for p in site.posts %}{{ p.excerpt }}{% endfor %}")
    dest = build_site(files)
    refute_includes File.read(File.join(dest, "index.html")), "<nav"
  end
end
