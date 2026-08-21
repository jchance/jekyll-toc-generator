require_relative "lib/jekyll-toc-generator/version"

Gem::Specification.new do |spec|
  spec.name          = "jekyll-toc-generator"
  spec.version       = Jekyll::TocGenerator::VERSION
  spec.authors       = ["Jason Chance"]
  spec.email         = ["jason@jasonchance.com"]
  spec.summary       = "Hook-based table of contents injection for Jekyll — no Liquid tag needed."
  spec.homepage      = "https://github.com/jchance/jekyll-toc-generator"
  spec.license       = "MIT"
  spec.required_ruby_version = ">= 2.7"

  spec.files         = Dir["lib/**/*", "LICENSE.txt", "README.md"]
  spec.require_paths = ["lib"]

  spec.add_dependency "jekyll", ">= 4.0"
end
