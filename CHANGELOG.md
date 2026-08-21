# Changelog

All notable changes to this project will be documented in this file.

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
