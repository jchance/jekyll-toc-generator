require "minitest/autorun"
require_relative "../lib/jekyll-toc-generator/toc_builder"

class TocBuilderTest < Minitest::Test
  include Jekyll::TocGenerator

  # Helper: HTML with N h2 headings
  def html_with_h2s(n, extra: "")
    headings = n.times.map { |i| "<h2>Heading #{i + 1}</h2><p>Content</p>" }.join("\n")
    headings + extra
  end

  # -------------------------------------------------------------------------
  # 1. Two h2s → TOC injected before first h2
  # -------------------------------------------------------------------------
  def test_two_h2s_injects_toc
    html = "<h2>First</h2><p>A</p><h2>Second</h2><p>B</p>"
    result = TocBuilder.new(html).build
    assert_includes result, "<nav class=\"toc\""
    assert result.index("<nav") < result.index("<h2>First</h2>"),
           "TOC should appear before first h2"
  end

  # -------------------------------------------------------------------------
  # 2. One h2 (below min_headings default of 2) → no TOC
  # -------------------------------------------------------------------------
  def test_one_h2_no_toc
    html = "<h2>Only Heading</h2><p>content</p>"
    result = TocBuilder.new(html).build
    refute_includes result, "<nav"
    assert_equal html, result
  end

  # -------------------------------------------------------------------------
  # 3. h2 + h3 → h3 nested under parent h2
  # -------------------------------------------------------------------------
  def test_h3_nested_under_h2
    html = "<h2>Section</h2><h3>Sub</h3><h2>Another</h2>"
    result = TocBuilder.new(html).build
    assert_includes result, "toc__sublist"
    assert_includes result, "toc__item--sub"
    assert result.index("toc__sublist") > result.index("toc__item"),
           "sublist should appear after parent item"
  end

  # -------------------------------------------------------------------------
  # 4. Multiple h3s under same h2 → all nested
  # -------------------------------------------------------------------------
  def test_multiple_h3s_under_h2
    html = "<h2>Section</h2><h3>Sub A</h3><h3>Sub B</h3><h2>Other</h2>"
    result = TocBuilder.new(html).build
    assert_includes result, "Sub A"
    assert_includes result, "Sub B"
    assert_equal 2, result.scan("toc__item--sub").size
  end

  # -------------------------------------------------------------------------
  # 5. h3 with no preceding h2 → treated as top-level item
  # -------------------------------------------------------------------------
  def test_h3_no_preceding_h2_is_top_level
    html = "<h3>Orphan Sub</h3><h2>First</h2><h2>Second</h2>"
    result = TocBuilder.new(html).build
    assert_includes result, "toc__item"
    # orphan sub should be a toc__item not toc__item--sub
    orphan_pos = result.index("Orphan Sub")
    sub_class_pos = result.index("toc__item--sub")
    assert sub_class_pos.nil? || orphan_pos < sub_class_pos,
           "orphan h3 should be rendered as top-level item"
  end

  # -------------------------------------------------------------------------
  # 6. Custom title config
  # -------------------------------------------------------------------------
  def test_custom_title
    html = "<h2>First</h2><h2>Second</h2>"
    result = TocBuilder.new(html, "title" => "Contents").build
    assert_includes result, ">Contents</h2>"
  end

  # -------------------------------------------------------------------------
  # 7. Custom min_headings: 1 → TOC for single h2
  # -------------------------------------------------------------------------
  def test_custom_min_headings_one
    html = "<h2>Only</h2><p>content</p>"
    result = TocBuilder.new(html, "min_headings" => 1).build
    assert_includes result, "<nav"
  end

  # -------------------------------------------------------------------------
  # 8. Slugify: "Hello World!" → "hello-world"
  # -------------------------------------------------------------------------
  def test_slugify_hello_world
    builder = TocBuilder.new("")
    assert_equal "hello-world", builder.send(:slugify, "Hello World!")
  end

  # -------------------------------------------------------------------------
  # 9. Slugify: "What's New?" → "whats-new"
  # -------------------------------------------------------------------------
  def test_slugify_whats_new
    builder = TocBuilder.new("")
    assert_equal "whats-new", builder.send(:slugify, "What's New?")
  end

  # -------------------------------------------------------------------------
  # 10. Headings with inner HTML (<strong>) → stripped for link text
  # -------------------------------------------------------------------------
  def test_inner_html_stripped
    html = "<h2><strong>Bold Heading</strong></h2><h2>Second</h2>"
    result = TocBuilder.new(html).build
    assert_includes result, ">Bold Heading</a>"
    # The TOC link anchor must not contain <strong>
    nav_html = result[result.index("<nav")..result.index("</nav>") + 5]
    refute_includes nav_html, "<strong>"
  end

  # -------------------------------------------------------------------------
  # 11. Empty HTML → no TOC, returned as-is
  # -------------------------------------------------------------------------
  def test_empty_html
    result = TocBuilder.new("").build
    assert_equal "", result
  end

  # -------------------------------------------------------------------------
  # 12. No headings → no TOC
  # -------------------------------------------------------------------------
  def test_no_headings
    html = "<p>Just a paragraph.</p>"
    result = TocBuilder.new(html).build
    assert_equal html, result
  end

  # -------------------------------------------------------------------------
  # 13. TOC nav has aria-label="Table of contents"
  # -------------------------------------------------------------------------
  def test_aria_label
    html = "<h2>One</h2><h2>Two</h2>"
    result = TocBuilder.new(html).build
    assert_includes result, 'aria-label="Table of contents"'
  end

  # -------------------------------------------------------------------------
  # 14. TOC injected immediately before first h2 tag
  # -------------------------------------------------------------------------
  def test_injected_immediately_before_first_h2
    html = "<p>Intro</p><h2>First</h2><h2>Second</h2>"
    result = TocBuilder.new(html).build
    nav_end = result.index("</nav>") + "</nav>".length
    h2_start = result.index("<h2>First</h2>")
    assert_equal nav_end, h2_start,
                 "TOC </nav> should be immediately followed by first <h2>"
  end

  # -------------------------------------------------------------------------
  # 15. Default TOC title is "Table of Contents"
  # -------------------------------------------------------------------------
  def test_default_title
    html = "<h2>First</h2><h2>Second</h2>"
    result = TocBuilder.new(html).build
    assert_includes result, ">Table of Contents</h2>"
  end

  # -------------------------------------------------------------------------
  # 16. Slug appears as href in TOC link
  # -------------------------------------------------------------------------
  def test_slug_in_href
    html = "<h2>Hello World!</h2><h2>Second</h2>"
    result = TocBuilder.new(html).build
    assert_includes result, 'href="#hello-world"'
  end

  # -------------------------------------------------------------------------
  # 17. toc__list class on outer ul
  # -------------------------------------------------------------------------
  def test_toc_list_class
    html = "<h2>A</h2><h2>B</h2>"
    result = TocBuilder.new(html).build
    assert_includes result, 'class="toc__list"'
  end

  # -------------------------------------------------------------------------
  # 18. toc__item class on h2 list items
  # -------------------------------------------------------------------------
  def test_toc_item_class
    html = "<h2>A</h2><h2>B</h2>"
    result = TocBuilder.new(html).build
    assert_includes result, 'class="toc__item"'
  end

  # -------------------------------------------------------------------------
  # 19. Three h2s all appear in TOC
  # -------------------------------------------------------------------------
  def test_three_h2s_all_in_toc
    html = "<h2>Alpha</h2><h2>Beta</h2><h2>Gamma</h2>"
    result = TocBuilder.new(html).build
    assert_includes result, ">Alpha</a>"
    assert_includes result, ">Beta</a>"
    assert_includes result, ">Gamma</a>"
  end

  # -------------------------------------------------------------------------
  # 20. min_headings: 3 with only 2 h2s → no TOC
  # -------------------------------------------------------------------------
  def test_min_headings_3_with_2_h2s
    html = "<h2>One</h2><h2>Two</h2>"
    result = TocBuilder.new(html, "min_headings" => 3).build
    refute_includes result, "<nav"
  end

  # -------------------------------------------------------------------------
  # 21. Slugify handles leading/trailing hyphens
  # -------------------------------------------------------------------------
  def test_slugify_trims_hyphens
    builder = TocBuilder.new("")
    assert_equal "foo-bar", builder.send(:slugify, "--Foo Bar--")
  end

  # -------------------------------------------------------------------------
  # 22. Nil HTML → returned as-is (nil)
  # -------------------------------------------------------------------------
  def test_nil_html
    result = TocBuilder.new(nil).build
    assert_nil result
  end
end
