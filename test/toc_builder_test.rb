require_relative "test_helper"

class TocBuilderTest < Minitest::Test
  include Jekyll::TocGenerator
  include TocTestHelpers

  def build(html, config = {})
    TocBuilder.new(html, config).build
  end

  # --- Basics ---------------------------------------------------------------

  def test_two_h2s_injects_toc_before_first_h2
    html = "<p>Intro</p><h2 id=\"first\">First</h2><p>A</p><h2 id=\"second\">Second</h2>"
    result = build(html)
    assert_includes result, "<nav class=\"toc\""
    nav_end = result.index("</nav>") + "</nav>".length
    assert_equal nav_end, result.index("<h2 id=\"first\">First</h2>")
  end

  def test_one_h2_no_toc
    html = "<h2>Only Heading</h2><p>content</p>"
    assert_equal html, build(html)
  end

  def test_h3_nested_under_h2
    result = build("<h2 id=\"a\">Section</h2><h3 id=\"b\">Sub</h3><h2 id=\"c\">Another</h2>")
    nav = nav_of(result)
    assert_includes nav, "toc__sublist"
    assert_equal 1, nav.scan("toc__item--sub").size
    assert nav.index("toc__sublist") > nav.index("toc__item")
  end

  def test_multiple_h3s_under_h2
    result = build("<h2 id=\"a\">Section</h2><h3 id=\"b\">Sub A</h3><h3 id=\"c\">Sub B</h3><h2 id=\"d\">Other</h2>")
    assert_equal 2, nav_of(result).scan("toc__item--sub").size
  end

  def test_h3_without_preceding_h2_is_top_level
    nav = nav_of(build("<h3 id=\"o\">Orphan Sub</h3><h2 id=\"a\">First</h2><h2 id=\"b\">Second</h2>"))
    assert_match(/<li class="toc__item"><a href="#o">Orphan Sub<\/a>/, nav)
    assert_equal 0, nav.scan("toc__item--sub").size
  end

  def test_custom_min_headings_one
    assert_includes build("<h2>Only</h2><p>x</p>", "min_headings" => 1), "<nav"
  end

  def test_min_headings_3_with_2_h2s
    refute_includes build("<h2>One</h2><h2>Two</h2>", "min_headings" => 3), "<nav"
  end

  def test_empty_and_nil_and_headingless_html
    assert_equal "", build("")
    assert_nil build(nil)
    assert_equal "<p>Just a paragraph.</p>", build("<p>Just a paragraph.</p>")
  end

  def test_toc_classes_and_default_title
    nav = nav_of(build("<h2 id=\"a\">A</h2><h2 id=\"b\">B</h2>"))
    assert_includes nav, 'class="toc__list"'
    assert_includes nav, 'class="toc__item"'
    assert_includes nav, "Table of Contents</h2>"
  end

  # --- Fix 6: accessibility and title --------------------------------------

  def test_nav_is_labelled_by_its_title_without_duplicate_aria_label
    nav = nav_of(build("<h2>One</h2><h2>Two</h2>"))
    assert_match(/<nav class="toc" aria-labelledby="toc-title">/, nav)
    assert_includes nav, '<h2 class="toc__title" id="toc-title">Table of Contents</h2>'
    refute_includes nav, "aria-label="
  end

  def test_title_is_never_listed_in_the_toc
    nav = nav_of(build("<h2>One</h2><h2>Two</h2>", "title" => "Contents"))
    refute_includes nav, 'href="#toc-title"'
    assert_equal 2, nav.scan("<a ").size
  end

  def test_title_tag_option
    nav = nav_of(build("<h2>One</h2><h2>Two</h2>", "title_tag" => "p"))
    assert_includes nav, '<p class="toc__title" id="toc-title">Table of Contents</p>'
  end

  def test_invalid_title_tag_falls_back_to_h2
    nav = nav_of(build("<h2>One</h2><h2>Two</h2>", "title_tag" => "script"))
    assert_includes nav, '<h2 class="toc__title"'
  end

  def test_title_can_be_turned_off
    [false, ""].each do |off|
      nav = nav_of(build("<h2>One</h2><h2>Two</h2>", "title" => off))
      refute_includes nav, "toc__title"
      refute_includes nav, "aria-labelledby"
      assert_includes nav, 'aria-label="Table of contents"'
    end
  end

  def test_title_id_does_not_collide_with_existing_id
    nav = nav_of(build("<h2 id=\"toc-title\">One</h2><h2>Two</h2>"))
    assert_includes nav, 'id="toc-title-1"'
    assert_includes nav, 'aria-labelledby="toc-title-1"'
  end

  # --- Fix 5: escaping and back-references ---------------------------------

  def test_title_is_escaped
    nav = nav_of(build("<h2>One</h2><h2>Two</h2>", "title" => "<b>Q&A</b> \"x\""))
    assert_includes nav, "&lt;b&gt;Q&amp;A&lt;/b&gt; &quot;x&quot;</h2>"
    refute_includes nav, "<b>"
  end

  def test_backreference_sequences_in_headings_and_title_are_literal
    html = render_markdown("## Alpha \\1 \\& \\0\n\n## Beta\n")
    result = build(html, "title" => "T \\1 \\& \\0")
    assert_includes result, "T \\1 \\&amp; \\0</h2>"
    assert_includes nav_of(result), ">Alpha \\1 \\&amp; \\0</a>"
    assert_equal 2, result.scan("Alpha \\1").size
  end

  # --- Fix 3: ids come from the document ------------------------------------

  def test_links_use_real_kramdown_ids
    html = render_markdown("## dup\n\n## dup\n\n## Café & Crème\n\n## foo_bar\n")
    nav = nav_of(build(html))
    assert_equal %w[dup dup-1 café--crème foo_bar], hrefs(nav)
    assert_includes nav, ">Café &amp; Crème</a>"
  end

  def test_content_is_unchanged_when_all_headings_have_ids
    html = render_markdown("## One\n\n## Two\n")
    result = build(html)
    assert_equal html, result.sub(nav_of(result), "")
  end

  def test_headings_without_ids_get_unique_ids_added
    html = "<h2>Same</h2><h2>Same</h2><h2 class=\"x\">Same</h2><h2 id=\"same-3\">Taken</h2>"
    result = build(html)
    assert_equal %w[same same-1 same-2 same-3], hrefs(nav_of(result))
    assert_includes result, '<h2 id="same">Same</h2>'
    assert_includes result, '<h2 id="same-1">Same</h2>'
    assert_includes result, '<h2 id="same-2" class="x">Same</h2>'
  end

  def test_generated_id_avoids_ids_elsewhere_in_content
    html = "<div id=\"hello-world\"></div><h2>Hello World!</h2><h2>Other</h2>"
    result = build(html)
    assert_includes hrefs(nav_of(result)), "hello-world-1"
    assert_includes result, '<h2 id="hello-world-1">Hello World!</h2>'
  end

  def test_empty_id_attribute_is_replaced
    result = build("<h2 id=\"\">Named</h2><h2>Other</h2>")
    assert_includes result, '<h2 id="named">Named</h2>'
    refute_includes result, 'id=""'
  end

  def test_single_quoted_id
    result = build("<h2 id='q'>Quoted</h2><h2 id=\"r\">R</h2>")
    assert_equal %w[q r], hrefs(nav_of(result))
  end

  def test_slugify_for_generated_ids
    b = TocBuilder.new("")
    assert_equal "hello-world", b.send(:slugify, "Hello World!")
    assert_equal "whats-new", b.send(:slugify, "What's New?")
    assert_equal "foo-bar", b.send(:slugify, "--Foo Bar--")
    assert_equal "foo_bar", b.send(:slugify, "foo_bar")
    assert_equal "café-crème", b.send(:slugify, "Café Crème")
    assert_equal "section", b.send(:slugify, "!!!")
  end

  # --- Heading text ---------------------------------------------------------

  def test_inline_markup_is_reduced_to_escaped_text
    html = render_markdown("## `code` and [a link](http://x.test) *em*\n\n## Plain\n")
    nav = nav_of(build(html))
    assert_includes nav, ">code and a link em</a>"
    refute_match(/<code|<em|<a href="http/, nav)
  end

  def test_entities_are_not_double_escaped_and_stray_markup_is_escaped
    nav = nav_of(build("<h2 id=\"a\">Tom &amp; Jerry &rsquo;s &lt;b&gt;</h2><h2 id=\"b\">B</h2>"))
    assert_includes nav, ">Tom &amp; Jerry &rsquo;s &lt;b&gt;</a>"
  end

  def test_headings_inside_pre_and_comments_are_ignored
    html = "<pre><h2>In pre</h2></pre><!-- <h2>Comment</h2> --><h2 id=\"a\">A</h2><h2 id=\"b\">B</h2>"
    nav = nav_of(build(html))
    assert_equal %w[a b], hrefs(nav)
    assert nav_of(build(html)) && build(html).index("<nav") > build(html).index("</pre>")
  end

  # --- Fix 4: levels, counting and nesting ---------------------------------

  def test_levels_3_produces_toc
    html = render_markdown("### One\n\n### Two\n")
    nav = nav_of(build(html, "levels" => [3]))
    assert_equal %w[one two], hrefs(nav)
    assert_equal 0, nav.scan("toc__item--sub").size
  end

  def test_levels_3_4_nest_h4_under_h3
    html = render_markdown("### A\n\n#### A1\n\n### B\n")
    nav = nav_of(build(html, "levels" => [3, 4]))
    assert_equal %w[a a1 b], hrefs(nav)
    assert_match(/<li class="toc__item"><a href="#a">A<\/a>\s*<ul class="toc__sublist">\s*<li class="toc__item--sub"><a href="#a1">A1<\/a>/, nav)
  end

  def test_min_headings_counts_headings_in_configured_levels
    html = render_markdown("## Only h2\n\n### S1\n\n### S2\n")
    assert_includes build(html, "min_headings" => 3), "<nav"
    refute_includes build(html, "min_headings" => 4), "<nav"
    refute_includes build(html, "levels" => [2], "min_headings" => 2), "<nav"
  end

  def test_h4_is_nested_not_flattened
    html = render_markdown("## A\n\n### A1\n\n#### A1a\n\n## B\n")
    nav = nav_of(build(html, "levels" => [2, 3, 4]))
    # A1a lives in a sublist inside A1's li, not alongside A1
    assert_match(/href="#a1">A1<\/a>\s*<ul class="toc__sublist">\s*<li class="toc__item--sub"><a href="#a1a">A1a<\/a><\/li>/, nav)
    assert_equal 2, nav.scan('<ul class="toc__sublist">').size
  end

  def test_skipped_level_h2_to_h4
    html = render_markdown("## A\n\n#### Deep\n\n## B\n")
    nav = nav_of(build(html, "levels" => [2, 3, 4]))
    assert_match(/href="#a">A<\/a>\s*<ul class="toc__sublist">\s*<li class="toc__item--sub"><a href="#deep">Deep/, nav)
    assert_equal %w[a deep b], hrefs(nav)
  end

  def test_levels_not_in_config_are_excluded
    html = render_markdown("## A\n\n### A1\n\n#### A1a\n\n## B\n")
    assert_equal %w[a a1 b], hrefs(nav_of(build(html)))
  end

  def test_levels_accepts_single_integer_and_strings
    html = render_markdown("### One\n\n### Two\n")
    assert_equal %w[one two], hrefs(nav_of(build(html, "levels" => 3)))
    assert_equal %w[one two], hrefs(nav_of(build(html, "levels" => ["3"])))
  end

  def test_toc_inserted_before_first_listed_heading_when_no_h2
    html = "<p>Intro</p><h3 id=\"a\">A</h3><h3 id=\"b\">B</h3>"
    result = build(html, "levels" => [3])
    assert_equal result.index("</nav>") + 6, result.index("<h3 id=\"a\">")
  end

  # --- Idempotency ----------------------------------------------------------

  def test_building_twice_does_not_add_a_second_toc
    once = build("<h2>One</h2><h2>Two</h2>")
    assert_equal once, build(once)
  end
end
