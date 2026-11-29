# Changelog

All notable changes to this project will be documented in this file.

## [0.2.0] - 2026-11-28

### Fixed
- The TOC is built from the document's own converted content, not the finished page. Headings from the layout (header, footer, sidebar) no longer appear in the TOC, and the TOC is no longer inserted before an `<h2>` in layout markup. The hook is now `:post_convert`.
- Posts no longer get the TOC twice. The hook is registered once for pages and documents, and injection skips content that already has a `<nav class="toc">`.
- Links use each heading's existing `id` (kramdown's, including `dup-1` style suffixes, accents and underscores). Only headings without an `id` get a generated one, which is added to the heading.
- `min_headings` counts headings in the configured `levels`, so `levels: [3]` and `[3, 4]` work. Deeper levels nest under their parent, including skipped levels (h2 then h4), instead of flattening.
- Headings or titles containing `\1` or `\&` are no longer read as regex back-references, and the title is HTML-escaped.
- TOC text is the heading's text content (inline code, links and emphasis removed, escaped). Headings in `<pre>`, comments and scripts are ignored.

### Changed
- The nav uses `aria-labelledby` pointing at the title (`id="toc-title"`) instead of a duplicate `aria-label`. Class names are unchanged.
- Generated ids keep underscores and non-ASCII letters, like kramdown (`foo_bar`, not `foo-bar`).
- Minimum Jekyll is now 4.2 (when `:post_convert` was added for pages and documents). Minimum Ruby is now 3.0.
- The TOC is only added to documents that output `.html`.
- The TOC is now part of the document's `content`, so it also appears wherever a site reuses `content`: feeds, search indexes and the like. Before, it was added to the finished page only.

### Added
- `title_tag` option (h1-h6, p, div, span) and `title: false` to drop the visible title; with no title the nav gets `aria-label`.
- Tests render Markdown through Jekyll, plus full-site build tests. `bundle exec rake` runs everything; CI runs Ruby 3.1 to 3.3.
- `changelog_uri` and `source_code_uri` gem metadata.

## [0.1.0] - 2025-08-21

### Added
- Initial release
- Hook-based TOC injection via `:post_render` hook — no Liquid tag required
- Supports `<h2>` and `<h3>` headings (configurable via `levels`)
- `min_headings` config to suppress TOC on short pages
- Configurable TOC title
- BEM CSS classes for easy styling
- `aria-label` on `<nav>` for accessibility
- Pure Ruby implementation — no Nokogiri dependency
