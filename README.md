# jekyll-toc-generator

Hook-based table of contents injection for Jekyll. Posts and pages with `toc: true` in frontmatter automatically get a TOC injected, with no Liquid tag required in the content.

## Installation

Add to your Jekyll site's `Gemfile`:

```ruby
gem "jekyll-toc-generator"
```

Then add to `_config.yml`:

```yaml
plugins:
  - jekyll-toc-generator
```

Run `bundle install`.

## Usage

Add `toc: true` to any post or page frontmatter:

```yaml
---
title: My Long Post
toc: true
---
```

The plugin builds a `<nav class="toc">` from the headings in that document's own content and inserts it right before the first `<h2>`. It runs after Markdown is converted and before your layout is applied, so headings in your header, footer or sidebar never show up in the TOC and the TOC never lands in layout markup. Posts, pages and collection documents each get one TOC.

The plugin only touches pages that output HTML. If the content already contains a `<nav class="toc">`, it is left alone.

## Configuration

All options are optional. Add to `_config.yml`:

```yaml
toc:
  min_headings: 2      # skip the TOC if fewer than N headings are listed (default: 2)
  title: "Contents"    # visible title; false or "" turns it off (default: "Table of Contents")
  title_tag: h2        # element for the title: h1-h6, p, div or span (default: h2)
  levels: [2, 3]       # heading levels to list (default: [2, 3])
```

### Options

| Option | Default | Description |
|---|---|---|
| `min_headings` | `2` | Minimum number of headings (in the configured `levels`) needed to add a TOC |
| `title` | `"Table of Contents"` | Visible title text, escaped for you. Set `false` or `""` to drop the title |
| `title_tag` | `"h2"` | Element used for the title. Use `p` if you don't want the title in the page's heading outline |
| `levels` | `[2, 3]` | Heading levels to list. Deeper levels nest under the closest earlier heading, including when a level is skipped (an `<h4>` right after an `<h2>`) |

## TOC HTML Structure

```html
<nav class="toc" aria-labelledby="toc-title">
  <h2 class="toc__title" id="toc-title">Table of Contents</h2>
  <ul class="toc__list">
    <li class="toc__item"><a href="#heading-slug">Heading Text</a>
      <ul class="toc__sublist">
        <li class="toc__item--sub"><a href="#sub-heading-slug">Sub Heading</a></li>
      </ul>
    </li>
  </ul>
</nav>
```

The `<nav>` is labelled by its title through `aria-labelledby`. With `title: false` it gets `aria-label="Table of contents"` instead. The title is never listed as a TOC entry. If the title id would clash with an id in your content, it becomes `toc-title-1` and so on.

### CSS Classes

| Class | Element | Description |
|---|---|---|
| `.toc` | `<nav>` | Outer TOC container |
| `.toc__title` | `<h2>` (or `title_tag`) | TOC title |
| `.toc__list` | `<ul>` | Top-level heading list |
| `.toc__item` | `<li>` | Top-level heading item |
| `.toc__sublist` | `<ul>` | Nested subheading list (used at every depth) |
| `.toc__item--sub` | `<li>` | Subheading item (used at every depth) |

### Example CSS

```css
.toc {
  background: #f8f8f8;
  border: 1px solid #ddd;
  border-radius: 4px;
  padding: 1rem 1.5rem;
  margin-bottom: 2rem;
  display: inline-block;
  min-width: 200px;
}

.toc__title {
  font-size: 1rem;
  margin: 0 0 0.5rem;
  font-weight: 600;
}

.toc__list,
.toc__sublist {
  list-style: none;
  margin: 0;
  padding: 0;
}

.toc__sublist {
  padding-left: 1rem;
}

.toc__item,
.toc__item--sub {
  margin: 0.25rem 0;
}
```

## Heading IDs

Each TOC link points at the `id` the heading already has. With kramdown (Jekyll's default), that means duplicate headings link to `dup`, `dup-1` and so on, and `Café & Crème` links to `#café--crème`, exactly as kramdown wrote them.

If a heading has no `id` (raw HTML, or kramdown's `auto_ids` turned off), the plugin makes one and adds it to the heading so the link works:

- Lowercase, with punctuation removed and spaces turned into `-`
- Letters in any script, digits and underscores are kept
- Made unique against every id in the content with a `-1`, `-2` suffix

Example: `"What's New?"` becomes `id="whats-new"`.

The TOC text is each heading's text content, so inline code, links and emphasis are reduced to plain, escaped text. Headings inside `<pre>` blocks, comments and `<script>` are ignored.

## Requirements

- Jekyll >= 4.2 (the `:post_convert` hook arrived in 4.2.0)
- Ruby >= 3.0
- No additional gem dependencies (pure Ruby, no Nokogiri)

## License

MIT © Jason Chance 2026
