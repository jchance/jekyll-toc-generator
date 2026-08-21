# Contributing to jekyll-toc-generator

Thanks for your interest in contributing!

## Reporting Issues

Open an issue on [GitHub](https://github.com/jchance/jekyll-toc-generator/issues) with:
- Jekyll version (`bundle exec jekyll --version`)
- Ruby version (`ruby --version`)
- Minimal reproduction case (frontmatter + markdown that triggers the bug)

## Pull Requests

1. Fork the repo and create a feature branch
2. Write tests for any new behavior in `test/toc_builder_test.rb`
3. Run the test suite: `bundle exec ruby -Ilib test/toc_builder_test.rb`
4. Ensure all tests pass before opening a PR
5. Keep PRs focused — one concern per PR

## Local Setup

```sh
git clone https://github.com/jchance/jekyll-toc-generator
cd jekyll-toc-generator
bundle install
bundle exec ruby -Ilib test/toc_builder_test.rb
```

## Code Style

- Standard Ruby conventions
- No external gem dependencies in the plugin itself (keep it pure stdlib)
- `TocBuilder` must remain Jekyll-free for isolated unit testing

## License

By contributing, you agree your contributions are licensed under the MIT License.
