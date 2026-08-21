require "jekyll-toc-generator/version"
require "jekyll-toc-generator/toc_builder"

Jekyll::Hooks.register [:posts, :pages, :documents], :post_render do |doc|
  next unless doc.data["toc"] == true

  config = doc.site.config["toc"] || {}
  builder = Jekyll::TocGenerator::TocBuilder.new(doc.output, config)
  doc.output = builder.build
end
