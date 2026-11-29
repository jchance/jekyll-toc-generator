require "jekyll"
require "jekyll-toc-generator/version"
require "jekyll-toc-generator/toc_builder"

# Runs once per page or document, after Markdown is converted and before the
# layout is applied, so only the document's own headings are used and the TOC
# is inserted into the document's own content.
#
# Posts and other collection documents are documents: Jekyll fires the
# collection's hook (:posts) and :documents for them, so registering for
# :documents (plus :pages) covers everything exactly once.
Jekyll::Hooks.register [:pages, :documents], :post_convert do |doc|
  next unless doc.data["toc"] == true
  next unless doc.output_ext == ".html"

  config = doc.site.config["toc"] || {}
  doc.content = Jekyll::TocGenerator::TocBuilder.new(doc.content, config).build
end
