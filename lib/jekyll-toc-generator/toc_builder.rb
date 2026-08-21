module Jekyll
  module TocGenerator
    class TocBuilder
      def initialize(html, config = {})
        @html = html
        @min_headings = config["min_headings"] || 2
        @title = config["title"] || "Table of Contents"
        @levels = config["levels"] || [2, 3]
      end

      def build
        return @html if @html.nil? || @html.empty?

        headings = extract_headings
        h2s = headings.select { |h| h[:level] == 2 }
        return @html if h2s.size < @min_headings

        toc_html = build_toc(headings)
        inject_toc(toc_html)
      end

      private

      def extract_headings
        levels_pattern = @levels.map(&:to_s).join
        headings = []
        @html.scan(/<h([#{levels_pattern}])[^>]*>(.*?)<\/h\1>/im) do |level, content|
          text = strip_tags(content)
          headings << { level: level.to_i, text: text, slug: slugify(text) }
        end
        headings
      end

      def strip_tags(html)
        html.gsub(/<[^>]+>/, "").strip
      end

      def slugify(text)
        text.downcase.gsub(/[^\w\s-]/, "").gsub(/[\s_]+/, "-").gsub(/^-+|-+$/, "")
      end

      def build_toc(headings)
        items_html = build_items(headings)
        <<~HTML
          <nav class="toc" aria-label="Table of contents">
            <h2 class="toc__title">#{@title}</h2>
            <ul class="toc__list">
          #{items_html.chomp}
            </ul>
          </nav>
        HTML
      end

      def build_items(headings)
        html = ""
        current_h2 = nil
        pending_subs = []

        flush = lambda do
          if current_h2
            html += "    <li class=\"toc__item\"><a href=\"##{current_h2[:slug]}\">#{current_h2[:text]}</a>"
            unless pending_subs.empty?
              html += "\n      <ul class=\"toc__sublist\">\n"
              pending_subs.each do |sub|
                html += "        <li class=\"toc__item--sub\"><a href=\"##{sub[:slug]}\">#{sub[:text]}</a></li>\n"
              end
              html += "      </ul>\n    "
            end
            html += "</li>\n"
            pending_subs = []
            current_h2 = nil
          end
        end

        headings.each do |h|
          if h[:level] == 2
            flush.call
            current_h2 = h
          else
            if current_h2
              pending_subs << h
            else
              # h3 with no preceding h2 — treat as top-level
              html += "    <li class=\"toc__item\"><a href=\"##{h[:slug]}\">#{h[:text]}</a></li>\n"
            end
          end
        end

        flush.call
        html
      end

      def inject_toc(toc_html)
        first_h2 = @html.match(/<h2[^>]*>/i)
        return @html unless first_h2

        @html.sub(first_h2[0], toc_html.chomp + first_h2[0])
      end
    end
  end
end
