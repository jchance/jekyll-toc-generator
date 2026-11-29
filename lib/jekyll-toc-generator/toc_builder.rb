require "cgi"

module Jekyll
  module TocGenerator
    # Builds a table of contents from a document's converted HTML (the content
    # before the layout is applied) and inserts it into that same HTML.
    #
    # Links point at the `id` attribute each heading already has (kramdown adds
    # these). A heading with no id gets a unique one, which is written back to
    # the heading so the link has somewhere to land.
    class TocBuilder
      DEFAULT_TITLE = "Table of Contents".freeze
      DEFAULT_LEVELS = [2, 3].freeze
      TITLE_TAGS = %w[h1 h2 h3 h4 h5 h6 p div span].freeze
      TITLE_ID = "toc-title".freeze

      HEADING = %r{<h([1-6])((?:\s[^>]*)?)>(.*?)</h\1\s*>}im
      ID_ATTR = /\sid\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>]+))/i
      ANY_ID_ATTR = /\sid\s*=\s*(?:"([^"]+)"|'([^']+)'|([^\s"'>]+))/i
      # Regions where something that looks like a heading is not one.
      IGNORED = [
        /<!--.*?-->/m,
        %r{<pre\b.*?</pre\s*>}im,
        %r{<script\b.*?</script\s*>}im,
        %r{<style\b.*?</style\s*>}im,
        %r{<textarea\b.*?</textarea\s*>}im
      ].freeze

      Heading = Struct.new(:level, :text, :id, :children)

      def initialize(html, config = {})
        config ||= {}
        @html = html
        @min_headings = integer_option(config["min_headings"], 2)
        @levels = normalize_levels(config["levels"])
        @title = config.key?("title") ? config["title"] : DEFAULT_TITLE
        @title = nil if @title == false || @title.to_s.strip.empty?
        @title_tag = TITLE_TAGS.include?(config["title_tag"].to_s.downcase) ? config["title_tag"].to_s.downcase : "h2"
      end

      def build
        return @html if @html.nil? || @html.empty?
        return @html if @html.include?('<nav class="toc"')

        found = find_headings
        listed = found.select { |h| @levels.include?(h[:level]) && !h[:text].empty? }
        return @html if listed.empty? || listed.size < @min_headings

        edits = {}
        taken = assign_ids(found, listed, edits)
        tree = build_tree(listed)

        anchor = found.find { |h| h[:level] == 2 } || listed.first
        toc = build_toc(tree, taken)
        edits[anchor[:start]] = toc.chomp + (edits[anchor[:start]] || @html[anchor[:start], anchor[:tag].length])
        splice(edits, found, anchor)
      end

      private

      def integer_option(value, default)
        Integer(value)
      rescue ArgumentError, TypeError
        default
      end

      def normalize_levels(value)
        levels = Array(value.nil? ? DEFAULT_LEVELS : value).map { |l| Integer(l.to_s, exception: false) }
        levels = levels.compact.select { |l| (1..6).cover?(l) }.uniq
        levels.empty? ? DEFAULT_LEVELS : levels
      end

      # Every heading in the content, with positions, skipping look-alikes in
      # code blocks, comments and scripts.
      def find_headings
        ignored = ignored_ranges
        headings = []
        pos = 0
        while (m = HEADING.match(@html, pos))
          pos = m.end(0)
          next if ignored.any? { |r| r.cover?(m.begin(0)) }

          attrs = m[2].to_s
          id = attrs[ID_ATTR, 1] || attrs[ID_ATTR, 2] || attrs[ID_ATTR, 3]
          headings << {
            level: m[1].to_i, attrs: attrs, id: (id.nil? || id.strip.empty? ? nil : id),
            text: heading_text(m[3]), start: m.begin(0),
            tag: "<h#{m[1]}#{attrs}>"
          }
        end
        headings
      end

      def ignored_ranges
        IGNORED.flat_map do |re|
          ranges = []
          pos = 0
          while (m = re.match(@html, pos))
            ranges << (m.begin(0)...m.end(0))
            pos = m.end(0)
          end
          ranges
        end
      end

      # Text content of the heading's inner HTML. The input is already HTML
      # text, so entities are kept as they are; anything that could still be
      # read as markup is escaped.
      def heading_text(inner)
        text = inner.gsub(/<!--.*?-->/m, "").gsub(/<[^>]*>/m, "")
        text = text.gsub(/&(?!(?:[a-zA-Z][a-zA-Z0-9]*|#\d+|#[xX]\h+);)/, "&amp;")
        text = text.gsub("<", "&lt;").gsub(">", "&gt;")
        text.gsub(/\s+/, " ").strip
      end

      # Gives every listed heading without an id a unique one, unique against
      # every id already in the content. Returns the set of ids in use.
      def assign_ids(found, listed, edits)
        taken = {}
        @html.scan(ANY_ID_ATTR) { |a, b, c| taken[a || b || c] = true }
        listed.each do |h|
          next if h[:id]

          base = slugify(h[:text])
          candidate = base
          n = 0
          while taken[candidate]
            n += 1
            candidate = "#{base}-#{n}"
          end
          taken[candidate] = true
          h[:id] = candidate
          edits[h[:start]] = with_id(h)
        end
        taken
      end

      def with_id(heading)
        attrs = heading[:attrs]
        attrs = attrs.sub(ID_ATTR, "") # drop an empty id=""
        "<h#{heading[:level]} id=\"#{heading[:id]}\"#{attrs}>"
      end

      # Text to anchor-style slug. Keeps letters (any script), digits,
      # underscores and hyphens like kramdown does.
      def slugify(text)
        plain = CGI.unescapeHTML(text.to_s)
        slug = plain.downcase.gsub(/[^\p{Alnum}\s_-]/, "").strip.gsub(/\s+/, "-").gsub(/\A-+|-+\z/, "")
        slug.empty? ? "section" : slug
      end

      # Nest by level. A heading becomes a child of the nearest earlier heading
      # with a lower level, so skipped levels (h2 then h4) still nest.
      def build_tree(listed)
        roots = []
        stack = []
        listed.each do |h|
          node = Heading.new(h[:level], h[:text], h[:id], [])
          stack.pop while stack.any? && stack.last.level >= node.level
          (stack.empty? ? roots : stack.last.children) << node
          stack << node
        end
        roots
      end

      def build_toc(tree, taken)
        title_id = unique_title_id(taken)
        open_tag = if @title
                     %(<nav class="toc" aria-labelledby="#{title_id}">)
                   else
                     '<nav class="toc" aria-label="Table of contents">'
                   end
        out = +"#{open_tag}\n"
        if @title
          out << %(  <#{@title_tag} class="toc__title" id="#{title_id}">#{CGI.escapeHTML(@title.to_s)}</#{@title_tag}>\n)
        end
        out << "  <ul class=\"toc__list\">\n"
        tree.each { |node| out << item_html(node, 1, "toc__item") }
        out << "  </ul>\n</nav>\n"
      end

      def unique_title_id(taken)
        id = TITLE_ID
        n = 0
        while taken[id]
          n += 1
          id = "#{TITLE_ID}-#{n}"
        end
        id
      end

      def item_html(node, depth, css)
        pad = "  " * (depth + 1)
        href = node.id.gsub('"', "&quot;")
        out = +"#{pad}<li class=\"#{css}\"><a href=\"##{href}\">#{node.text}</a>"
        if node.children.empty?
          out << "</li>\n"
        else
          out << "\n#{pad}  <ul class=\"toc__sublist\">\n"
          node.children.each { |child| out << item_html(child, depth + 2, "toc__item--sub") }
          out << "#{pad}  </ul>\n#{pad}</li>\n"
        end
        out
      end

      # Applies the heading and insertion edits. Edits replace the opening tag
      # that starts at the given offset; applied from the end so offsets hold.
      def splice(edits, found, anchor)
        result = @html.dup
        edits.keys.sort.reverse_each do |start|
          heading = found.find { |h| h[:start] == start }
          length = heading[:tag].length
          result[start, length] = edits[start]
        end
        result
      end
    end
  end
end
