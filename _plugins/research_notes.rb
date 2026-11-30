# frozen_string_literal: true

# Research Notebook support for Jekyll. See RESEARCH_NOTES.md.
#
# 1. Publication safeguard: a note (a file in _posts/) or an external post is
#    built only when its front matter says `published: true` (the boolean).
#    Missing, false or invalid values ("true", "yes") keep it out of every
#    output. Future-dated notes are kept out too. Preview flags (--unpublished,
#    --drafts) are refused in production builds.
# 2. Validation of published notes: title, type, duplicate URLs.
# 3. Links between notes: wiki links, backlinks and related notes.
# 4. Generated pages: category and tag archives, and the search index.
# 5. Markdown extensions: Obsidian callouts, wiki links, image embeds,
#    citations, inline $...$ maths, figure captions, table wrappers,
#    heading anchors and the table of contents.
# 6. Attachment protection: files under assets/notes/<folder>/ and
#    images/blog/<folder>/ are only deployed if a published note uses them.

require "cgi"
require "json"
require "set"
require "uri"

module ResearchNotes
  ATTACHMENT_ROOTS = %w[assets/notes images/blog].freeze
  IMAGE_EXT = /\.(png|jpe?g|gif|webp|svg|avif)\z/i.freeze
  FENCE = /\A( {0,3})(`{3,}|~{3,})/.freeze

  class << self
    attr_accessor :registry
  end
  self.registry = {}

  module_function

  def settings(site)
    site.data["notebook"] || {}
  end

  def preview?(site)
    site.config["unpublished"] || site.config["show_drafts"] ? true : false
  end

  def production?
    Jekyll.env == "production"
  end

  def slugify(text)
    Jekyll::Utils.slugify(text.to_s, :mode => "default")
  end

  # Matches kramdown's auto_ids closely enough for links to headings.
  def heading_id(text)
    id = text.to_s.gsub(/<[^>]*>/, "").downcase
    id = id.gsub(/[^\p{Word}\- ]/u, "").tr(" ", "-")
    id.sub(/\A[^\p{L}]+/u, "")
  end

  def strict_published?(doc)
    doc.data["published"] == true
  end

  def note_key(doc)
    (doc.data["slug"] || File.basename(doc.basename_without_ext).sub(/\A\d{4}-\d{2}-\d{2}-/, "")).to_s
  end

  def as_list(value)
    case value
    when nil then []
    when Array then value.compact.map(&:to_s).map(&:strip).reject(&:empty?)
    else value.to_s.split(",").map(&:strip).reject(&:empty?)
    end
  end

  def log(site, message, detail: false)
    return if detail && production?

    Jekyll.logger.info "Research notes:", message
  end

  def warn(message)
    Jekyll.logger.warn "Research notes:", message
  end

  def fail!(message)
    raise Jekyll::Errors::FatalException, "Research notes: #{message}"
  end

  # Splits Markdown into [:code, text] and [:text, text] parts, so that
  # transformations never touch fenced code blocks.
  def segments(markdown)
    parts = []
    buffer = +""
    fence = nil
    markdown.each_line do |line|
      if fence
        buffer << line
        if line =~ /\A {0,3}#{Regexp.escape(fence[0])}{#{fence.length},}\s*\z/
          parts << [:code, buffer]
          buffer = +""
          fence = nil
        end
      elsif (m = line.match(FENCE))
        parts << [:text, buffer] unless buffer.empty?
        buffer = +line
        fence = m[2]
      else
        buffer << line
      end
    end
    parts << [fence ? :code : :text, buffer] unless buffer.empty?
    parts
  end

  # Replaces inline code spans with placeholders while the block runs.
  def protect_inline_code(text)
    saved = []
    protected_text = text.gsub(/(`+)(.+?)\1/m) do
      saved << Regexp.last_match(0)
      "\u0000#{saved.length - 1}\u0000"
    end
    result = yield protected_text
    result.gsub(/\u0000(\d+)\u0000/) { saved[Regexp.last_match(1).to_i] }
  end

  def transform_text(markdown)
    segments(markdown).map { |kind, text| kind == :code ? text : yield(text) }.join
  end

  # Obsidian comments (%% ... %%) and HTML comments are private notes to
  # oneself; they are removed so they never reach the page source.
  def strip_comments(text)
    text.gsub(/%%.*?%%/m, "").gsub(/<!--.*?-->/m, "")
  end

  # ------------------------------------------------------------------
  # Callouts
  # ------------------------------------------------------------------

  def callout_types(site)
    @callout_cache ||= {}
    @callout_cache[site.object_id] ||= begin
      map = {}
      (settings(site)["callouts"] || {}).each do |key, info|
        map[key.to_s.downcase] = [key.to_s, info]
        as_list(info["aliases"]).each { |a| map[a.downcase] = [key.to_s, info] }
      end
      map
    end
  end

  CALLOUT_START = /\A( {0,3})>\s?\[!([A-Za-z][\w-]*)\]([+-]?)[ \t]*(.*?)\s*\z/.freeze

  def render_callouts(text, site)
    lines = text.lines
    out = +""
    i = 0
    while i < lines.length
      m = lines[i].match(CALLOUT_START)
      unless m
        out << lines[i]
        i += 1
        next
      end
      body = []
      i += 1
      while i < lines.length && lines[i] =~ /\A {0,3}>/
        body << lines[i].sub(/\A {0,3}> ?/, "")
        i += 1
      end
      out << callout_html(m[2], m[3], m[4], render_callouts(body.join, site), site)
    end
    out
  end

  def callout_html(name, fold, title, body, site)
    key, info = callout_types(site)[name.downcase] || ["note", (settings(site).dig("callouts", "note") || {})]
    label = info["label"] || key.capitalize
    voice = info["voice"] || "neutral"
    icon = CGI.escapeHTML(info["icon"].to_s)
    heading = title.to_s.empty? ? "" : %(<span class="callout__heading">#{CGI.escapeHTML(title)}</span>)
    title_html = %(<span class="callout__icon" aria-hidden="true">#{icon}</span>) +
                 %(<span class="callout__label">#{CGI.escapeHTML(label)}</span>#{heading})
    attrs = %(class="callout callout--#{key} callout--voice-#{voice}" data-callout="#{key}" data-voice="#{voice}")
    if fold.empty?
      "\n<aside #{attrs} markdown=\"1\">\n<p class=\"callout__title\" markdown=\"0\">#{title_html}</p>\n\n#{body}\n</aside>\n\n"
    else
      open = fold == "+" ? " open" : ""
      "\n<details #{attrs}#{open} markdown=\"1\">\n<summary class=\"callout__title\" markdown=\"0\">#{title_html}</summary>\n\n#{body}\n</details>\n\n"
    end
  end

  # ------------------------------------------------------------------
  # Wiki links, embeds and relative Markdown links
  # ------------------------------------------------------------------

  WIKI = /(!?)\[\[([^\[\]|#\n]+?)(?:#([^\[\]|\n]*))?(?:\|([^\[\]\n]*))?\]\]/.freeze

  def resolve(site, target)
    return nil if target.nil?

    key = URI.decode_www_form_component(target.to_s.strip).sub(/\.md\z/i, "").split("/").last.to_s.downcase
    reg = registry[site.object_id] || {}
    (reg[:lookup] || {})[key] || (reg[:lookup] || {})[slugify(key)]
  end

  def unresolved_span(text)
    %(<span class="wikilink wikilink--unresolved">#{CGI.escapeHTML(text)}</span>)
  end

  def render_links(text, site, doc)
    text = text.gsub(WIKI) do
      embed, target, heading, alias_text = Regexp.last_match.captures
      target = target.strip
      if embed == "!" && target =~ IMAGE_EXT
        alt = alias_text.to_s =~ /\A\d+(x\d+)?\z/ ? "" : alias_text.to_s
        "![#{alt}](#{target.gsub(" ", "%20")})"
      else
        shown = alias_text.to_s.strip
        shown = [target, heading].compact.reject(&:empty?).join(" › ") if shown.empty?
        found = resolve(site, target)
        if found
          anchor = heading.to_s.strip.empty? || heading.start_with?("^") ? "" : "##{heading_id(heading)}"
          "[#{shown}](#{found[:url]}#{anchor})"
        else
          note_unresolved(doc, target)
          unresolved_span(shown)
        end
      end
    end
    # Relative links to other Markdown files, as Obsidian writes them.
    text.gsub(/(?<!!)\[([^\]\n]+)\]\(<?([^)\s>]+?\.md)(#[^)\s>]*)?>?\)/i) do
      whole = Regexp.last_match(0)
      label, target, heading = Regexp.last_match.captures
      next whole if target =~ %r{\A[a-z]+://}i

      found = resolve(site, target)
      if found
        anchor = heading ? "##{heading_id(URI.decode_www_form_component(heading[1..]))}" : ""
        "[#{label}](#{found[:url]}#{anchor})"
      else
        note_unresolved(doc, target)
        unresolved_span(label)
      end
    end
  end

  def note_unresolved(doc, target)
    return if production? # Do not print the names of notes that may be private.

    warn "#{doc.relative_path}: link to \"#{target}\" does not match a published note; shown as plain text."
  end

  # ------------------------------------------------------------------
  # Citations: [@key] or [@a; @b], with references in front matter
  # ------------------------------------------------------------------

  def references(doc)
    refs = doc.data["references"]
    refs.is_a?(Array) ? refs.select { |r| r.is_a?(Hash) && r["id"] } : []
  end

  def short_label(ref)
    return ref["short"].to_s if ref["short"]

    authors = as_list(ref["authors"])
    year = ref["year"].to_s
    return ref["id"].to_s if authors.empty?

    last = authors.first.split(/\s+/).last
    names = authors.length > 2 ? "#{last} et al." : authors.map { |a| a.split(/\s+/).last }.join(" and ")
    year.empty? ? names : "#{names}, #{year}"
  end

  def render_citations(text, doc, state)
    by_id = references(doc).to_h { |r| [r["id"].to_s, r] }
    author_year = doc.data["citation_style"].to_s == "author-year"
    text.gsub(/\[((?:@[\w:.\-]+)(?:\s*;\s*@[\w:.\-]+)*)\](?!\()/) do
      keys = Regexp.last_match(1).scan(/@([\w:.\-]+)/).flatten
      parts = keys.map do |key|
        ref = by_id[key]
        unless ref
          warn "#{doc.relative_path}: no reference with id \"#{key}\"." unless production?
          next %(<span class="cite cite--missing">?#{CGI.escapeHTML(key)}</span>)
        end
        state[:order] << key unless state[:order].include?(key)
        number = state[:order].index(key) + 1
        state[:count][key] += 1
        label = author_year ? CGI.escapeHTML(short_label(ref)) : number.to_s
        %(<a class="cite" href="#ref-#{CGI.escapeHTML(key)}" id="cite-#{CGI.escapeHTML(key)}-#{state[:count][key]}">#{label}</a>)
      end
      author_year ? %(<span class="cite-group">(#{parts.join("; ")})</span>) : %(<span class="cite-group">[#{parts.join(", ")}]</span>)
    end
  end

  def reference_list(doc, order)
    refs = references(doc)
    cited = order.map { |key| refs.find { |r| r["id"].to_s == key } }.compact
    ordered = cited + (refs - cited)
    ordered.each_with_index.map do |ref, index|
      text = ref["text"].to_s
      if text.empty?
        authors = as_list(ref["authors"]).join(", ")
        pieces = []
        pieces << "#{authors}#{ref["year"] ? " (#{ref["year"]})" : ""}." unless authors.empty?
        pieces << "#{ref["title"]}." if ref["title"]
        pieces << "<em>#{CGI.escapeHTML(ref["venue"].to_s)}</em>." if ref["venue"]
        text = pieces.join(" ")
      end
      {
        "id" => ref["id"].to_s, "number" => index + 1, "text" => text, "short" => short_label(ref),
        "doi" => ref["doi"], "arxiv" => ref["arxiv"], "url" => ref["url"], "bibtex" => ref["bibtex"],
        "cited" => order.include?(ref["id"].to_s)
      }
    end
  end

  # ------------------------------------------------------------------
  # Inline maths: $x$ becomes $$x$$, which kramdown understands.
  # ------------------------------------------------------------------

  def render_inline_math(text)
    text.gsub(/(?<![\\$\w])\$(?=[^\s$])((?:\\\$|[^$\n])+?)(?<=[^\s\\])\$(?![\w$])/) { "$$#{Regexp.last_match(1)}$$" }
  end

  # ------------------------------------------------------------------
  # HTML after conversion
  # ------------------------------------------------------------------

  def asset_base(doc)
    "/assets/notes/#{note_key(doc)}/"
  end

  def relative_path?(path)
    path !~ %r{\A([a-z][a-z0-9+.\-]*:|/|#|\?)}i && !path.empty?
  end

  def post_convert(doc, site)
    html = doc.content
    base = site.baseurl.to_s + asset_base(doc)

    # Relative images and attachment links point into assets/notes/<slug>/.
    rewrite = lambda do |before, src, after|
      "#{before}#{relative_path?(src) ? base + src.sub(%r{\A\./}, "") : src}#{after}"
    end
    html = html.gsub(/(<img\b[^>]*?\ssrc=")([^"]+)(")/) { rewrite.call(*Regexp.last_match.captures) }
    html = html.gsub(/(<a\b[^>]*?\shref=")([^"]+\.(?:pdf|csv|zip|ipynb|py|txt|json|png|jpe?g|svg|webp|gif))(")/i) do
      rewrite.call(*Regexp.last_match.captures)
    end

    # An image alone in a paragraph, with a title, becomes a captioned figure.
    html = html.gsub(%r{<p>\s*(<img\b[^>]*?)\stitle="([^"]*)"([^>]*?)\s*/?>\s*</p>}) do
      "<figure class=\"note-figure\">#{Regexp.last_match(1)}#{Regexp.last_match(3)} loading=\"lazy\" /><figcaption>#{Regexp.last_match(2)}</figcaption></figure>"
    end
    html = html.gsub(/<img\b(?![^>]*\sloading=)/, '<img loading="lazy"')

    # Wide tables scroll inside their own box.
    html = html.gsub(%r{<table\b.*?</table>}m) do |table|
      %(<div class="table-wrap" tabindex="0" role="region" aria-label="Table">#{table}</div>)
    end

    # Heading anchors and the table of contents.
    toc = []
    html = html.gsub(%r{<h([2-4]) id="([^"]+)">(.*?)</h\1>}m) do
      level, id, inner = Regexp.last_match.captures
      text = CGI.unescapeHTML(inner.gsub(/<[^>]*>/, "")).strip
      toc << { "level" => level.to_i, "id" => id, "text" => text } if level.to_i <= 3
      %(<h#{level} id="#{id}">#{inner} <a class="heading-anchor" href="##{id}" aria-label="Link to the section #{CGI.escapeHTML(text)}">#</a></h#{level}>)
    end
    doc.data["toc"] = toc
    doc.data["has_math"] = true if html.include?("\\(") || html.include?("\\[")
    doc.data["has_mermaid"] = true if html.include?("language-mermaid")
    doc.content = html
  end
end

Jekyll::Hooks.register :posts, :pre_render do |doc|
  next unless doc.extname =~ /\A\.(md|markdown|mkd|mkdn|mdown)\z/i

  site = doc.site
  state = { :order => [], :count => Hash.new(0) }
  doc.content = ResearchNotes.transform_text(doc.content) do |text|
    text = ResearchNotes.strip_comments(text)
    text = ResearchNotes.render_callouts(text, site)
    ResearchNotes.protect_inline_code(text) do |t|
      t = ResearchNotes.render_links(t, site, doc)
      t = ResearchNotes.render_citations(t, doc, state)
      t = ResearchNotes.render_inline_math(t) if doc.data["math"] == true
      t
    end
  end
  doc.data["reference_list"] = ResearchNotes.reference_list(doc, state[:order])
end

Jekyll::Hooks.register :posts, :post_convert do |doc|
  ResearchNotes.post_convert(doc, doc.site)
end

module ResearchNotes
  class Generator < Jekyll::Generator
    safe true
    priority :highest

    def generate(site)
      @site = site
      @cfg = ResearchNotes.settings(site)
      guard_production!
      notes = select(site.posts.docs, "note")
      external = site.collections["external_posts"] ? select(site.collections["external_posts"].docs, "external post") : []
      site.instance_variable_set(:@post_attr_hash, {})

      validate(notes)
      notes.each { |doc| normalise(doc) }
      build_registry(notes)
      link_notes(notes)
      relate_notes(notes)
      site.data["notebook_index"] = taxonomy(notes, external)
      add_archives(notes)
      add_search_index(notes, external)
      protect_attachments(notes)
      ResearchNotes.log(site, "#{notes.count { |d| ResearchNotes.strict_published?(d) }} published notes, " \
                              "#{external.count { |d| ResearchNotes.strict_published?(d) }} external posts listed.")
    end

    private

    def guard_production!
      return unless ResearchNotes.production? && ResearchNotes.preview?(@site)

      ResearchNotes.fail!("--unpublished and --drafts are for local previews only. Remove them from production builds (JEKYLL_ENV=production).")
    end

    # Keeps only explicitly published, non-future documents (all of them in preview).
    def select(docs, kind)
      now = @site.time
      kept = []
      excluded = 0
      docs.each do |doc|
        published = doc.data["published"]
        reason =
          if published.nil? && doc.data["draft"] then "draft"
          elsif published.nil? then "no `published` field"
          elsif published == false then "published: false"
          elsif published != true then "invalid `published` value #{published.inspect} (use true or false)"
          elsif doc.date && doc.date.to_i > now.to_i then "dated in the future"
          end
        if reason.nil?
          kept << doc
        elsif ResearchNotes.preview?(@site)
          doc.data["notebook_preview"] = reason
          kept << doc
        else
          excluded += 1
          ResearchNotes.log(@site, "not publishing #{doc.relative_path} (#{reason}).", :detail => true)
        end
        if published && published != true && !ResearchNotes.production?
          ResearchNotes.warn("#{doc.relative_path}: invalid `published` value #{published.inspect}; the #{kind} is not published.")
        end
      end
      docs.replace(kept)
      ResearchNotes.log(@site, "#{excluded} unpublished #{kind}#{excluded == 1 ? "" : "s"} left out.") if excluded.positive?
      kept
    end

    def validate(notes)
      types = @cfg["types"] || {}
      seen = {}
      notes.each do |doc|
        next unless ResearchNotes.strict_published?(doc)

        path = doc.relative_path
        raw_front = File.exist?(doc.path) ? File.read(doc.path, :encoding => "UTF-8")[/\A---\s*\n(.*?)\n---/m, 1].to_s : ""
        if doc.data["title"].to_s.strip.empty? || raw_front !~ /^title:\s*\S/
          ResearchNotes.fail!("#{path} has no `title` in its front matter.")
        end
        ResearchNotes.fail!("#{path} is a demonstration note (demo: true) and cannot be published.") if doc.data["demo"] == true
        type = doc.data["type"]
        if type && !types.key?(type.to_s)
          ResearchNotes.fail!("#{path} has type \"#{type}\", which is not listed in _data/notebook.yml (types: #{types.keys.join(", ")}).")
        end
        ResearchNotes.warn("#{path} has no summary; the list will use its first paragraph.") if doc.data["summary"].to_s.strip.empty?
        if doc.data.key?("featured") && ![true, false].include?(doc.data["featured"])
          ResearchNotes.warn("#{path}: `featured` should be true or false.")
        end
        if doc.data["modified"] && doc.date && date_of(doc.data["modified"]) && date_of(doc.data["modified"]) < doc.date.to_date
          ResearchNotes.warn("#{path}: `modified` is earlier than the publication date.")
        end
        if (other = seen[doc.url])
          ResearchNotes.fail!("#{path} and #{other} would both be published at #{doc.url}. Give one of them a different `slug`.")
        end
        seen[doc.url] = path
      end
    end

    def date_of(value)
      value.respond_to?(:to_date) ? value.to_date : Date.parse(value.to_s)
    rescue ArgumentError
      nil
    end

    def normalise(doc)
      types = @cfg["types"] || {}
      type = (doc.data["type"] || "note").to_s
      doc.data["type"] = type
      doc.data["type_label"] = types.dig(type, "label") || "Note"
      doc.data["note_slug"] = ResearchNotes.note_key(doc)
      doc.data["categories"] = ResearchNotes.as_list(doc.data["categories"])
      doc.data["tags"] = ResearchNotes.as_list(doc.data["tags"])
      papers = doc.data["papers"].is_a?(Array) ? doc.data["papers"] : []
      papers = [doc.data["paper"]] + papers if doc.data["paper"].is_a?(Hash)
      blank = ->(v) { v.nil? || (v.respond_to?(:empty?) && v.empty?) }
      doc.data["paper_list"] = papers.select { |p| p.is_a?(Hash) }
                                     .map { |p| p.reject { |_k, v| blank.call(v) } }
                                     .reject(&:empty?)
      words = doc.content.gsub(/```.*?```/m, " ").split(/\s+/).length
      doc.data["reading_minutes"] = [(words.to_f / (@site.config["words_per_minute"] || 200)).ceil, 1].max
      modified = date_of(doc.data["modified"]) if doc.data["modified"]
      doc.data["updated"] = modified if modified && modified > doc.date.to_date
      doc.data["last_modified_at"] = doc.data["updated"] if doc.data["updated"]
      # Jekyll's automatic excerpt is made from the raw Markdown, before
      # comments are removed and wiki links resolved. Replace it with safe text,
      # since the RSS feed and lists use it.
      safe = doc.data["summary"].to_s.strip
      safe = plain_text(doc.content).split(/\s+/).first(50).join(" ") if safe.empty?
      doc.data["excerpt"] = safe
      doc.data["category_links"] = doc.data["categories"].map { |c| { "name" => c, "url" => "/notes/category/#{ResearchNotes.slugify(c)}/" } }
      doc.data["tag_links"] = doc.data["tags"].map { |t| { "name" => t, "url" => "/notes/tag/#{ResearchNotes.slugify(t)}/" } }
    end

    def build_registry(notes)
      lookup = {}
      notes.each do |doc|
        entry = { :url => doc.url, :title => doc.data["title"], :doc => doc }
        base = File.basename(doc.basename_without_ext)
        keys = [doc.data["note_slug"], base, base.sub(/\A\d{4}-\d{2}-\d{2}-/, ""), doc.data["title"].to_s]
        ResearchNotes.as_list(doc.data["aliases"]).each { |a| keys << a }
        keys.compact.each do |k|
          lookup[k.downcase] ||= entry
          lookup[ResearchNotes.slugify(k)] ||= entry
        end
      end
      ResearchNotes.registry[@site.object_id] = { :lookup => lookup }
    end

    # Finds the notes each note links to, from its Markdown source.
    def link_notes(notes)
      by_url = notes.to_h { |d| [d.url, d] }
      notes.each do |doc|
        targets = Set.new
        source = ResearchNotes.strip_comments(doc.content)
        source.scan(ResearchNotes::WIKI) do |embed, target, _h, _a|
          next if embed == "!" && target =~ ResearchNotes::IMAGE_EXT

          found = ResearchNotes.resolve(@site, target)
          targets << found[:doc] if found
        end
        source.scan(%r{\]\((?:#{Regexp.escape(@site.config["url"].to_s)})?(/(?:notes|blog)/(?!category/|tag/)[^)\s#?]+/?)}) do |(path)|
          slug = path.split("/").reject(&:empty?).last
          found = ResearchNotes.resolve(@site, slug)
          targets << found[:doc] if found
        end
        source.scan(/\]\(<?([^)\s>]+?\.md)(?:#[^)]*)?>?\)/i) do |(path)|
          found = ResearchNotes.resolve(@site, path)
          targets << found[:doc] if found
        end
        targets.delete(doc)
        doc.data["_links_to"] = targets.to_a
      end
      notes.each do |doc|
        doc.data["backlinks"] = notes.select { |other| other.data["_links_to"].include?(doc) }
                                     .sort_by { |d| [-d.date.to_i, d.data["title"].to_s] }
                                     .map { |d| summary_of(d) }
      end
      by_url.clear
    end

    # Deterministic scores: an explicit relation 5, a link either way 3,
    # each shared category 2, each shared tag 1. Ties: newer first, then title.
    def relate_notes(notes)
      explicit = Hash.new { |h, k| h[k] = Set.new }
      notes.each do |doc|
        ResearchNotes.as_list(doc.data["related_notes"]).each do |key|
          found = ResearchNotes.resolve(@site, key)
          next unless found && found[:doc] != doc

          explicit[doc] << found[:doc]
          explicit[found[:doc]] << doc
        end
      end
      limit = (@cfg["related_limit"] || 5).to_i
      notes.each do |doc|
        scored = notes.filter_map do |other|
          next if other == doc

          reasons = []
          score = 0
          if explicit[doc].include?(other)
            score += 5
            reasons << "related"
          end
          if doc.data["_links_to"].include?(other) || other.data["_links_to"].include?(doc)
            score += 3
            reasons << "linked"
          end
          cats = doc.data["categories"] & other.data["categories"]
          tags = doc.data["tags"] & other.data["tags"]
          score += 2 * cats.length + tags.length
          reasons << "shares #{(cats + tags).first(3).join(", ")}" unless (cats + tags).empty?
          [other, score, reasons] if score.positive?
        end
        doc.data["related"] = scored.sort_by { |o, s, _r| [-s, -o.date.to_i, o.data["title"].to_s] }
                                    .first(limit)
                                    .map { |o, s, r| summary_of(o).merge("score" => s, "reason" => r.join("; ")) }
      end
      notes.each { |doc| doc.data.delete("_links_to") }
    end

    def summary_of(doc)
      { "title" => doc.data["title"], "url" => doc.url, "date" => doc.date, "type_label" => doc.data["type_label"] }
    end

    def taxonomy(notes, external)
      areas = @cfg["areas"] || []
      area_names = areas.map { |a| a["name"] }
      count = Hash.new(0)
      tag_count = Hash.new(0)
      types = Hash.new(0)
      notes.each do |doc|
        doc.data["categories"].each { |c| count[c] += 1 }
        doc.data["tags"].each { |t| tag_count[t] += 1 }
        types[doc.data["type"]] += 1
      end
      external.each { |doc| types["external"] += 1 }
      ordered = count.keys.sort_by { |c| [area_names.index(c) || area_names.length, c.downcase] }
      categories = ordered.map do |c|
        topics = (areas.find { |a| a["name"] == c } || {})["topics"] || []
        {
          "name" => c, "slug" => ResearchNotes.slugify(c), "count" => count[c], "url" => "/notes/category/#{ResearchNotes.slugify(c)}/",
          "tags" => tag_count.keys.select { |t| topics.include?(t) }.sort_by(&:downcase).map { |t| tag_hash(t, tag_count) }
        }
      end
      grouped = categories.flat_map { |c| c["tags"].map { |t| t["name"] } }
      paths = (@cfg["reading_paths"] || []).filter_map do |path|
        items = ResearchNotes.as_list(path["notes"]).filter_map { |k| ResearchNotes.resolve(@site, k) }.map { |f| summary_of(f[:doc]) }
        path.merge("items" => items) if items.length >= 2
      end
      {
        "count" => notes.length, "external_count" => external.length,
        "published_count" => notes.count { |d| ResearchNotes.strict_published?(d) },
        "preview" => ResearchNotes.preview?(@site),
        "categories" => categories,
        "tags" => tag_count.keys.sort_by(&:downcase).map { |t| tag_hash(t, tag_count) },
        "other_tags" => (tag_count.keys - grouped).sort_by(&:downcase).map { |t| tag_hash(t, tag_count) },
        "types" => types.keys.sort.map { |t| { "key" => t, "label" => t == "external" ? "Published elsewhere" : (@cfg.dig("types", t, "label") || t), "count" => types[t] } },
        "reading_paths" => paths
      }
    end

    def tag_hash(tag, counts)
      { "name" => tag, "slug" => ResearchNotes.slugify(tag), "count" => counts[tag], "url" => "/notes/tag/#{ResearchNotes.slugify(tag)}/" }
    end

    def add_archives(notes)
      { "category" => "categories", "tag" => "tags" }.each do |kind, field|
        groups = Hash.new { |h, k| h[k] = [] }
        notes.each { |doc| doc.data[field].each { |name| groups[name] << doc } }
        groups.each do |name, docs|
          page = Jekyll::PageWithoutAFile.new(@site, @site.source, "notes/#{kind}/#{ResearchNotes.slugify(name)}", "index.html")
          page.data.merge!(
            "layout" => "notes-archive", "title" => name, "archive_kind" => kind,
            "description" => "Research notes #{kind == "tag" ? "tagged" : "in"} #{name}.",
            "notes" => docs.sort_by { |d| -d.date.to_i }
          )
          page.content = ""
          @site.pages << page
        end
      end
    end

    def plain_text(markdown)
      text = ResearchNotes.strip_comments(markdown).gsub(/^ {0,3}(`{3,}|~{3,}).*?^ {0,3}\1/m, " ")
      text = text.gsub(/<[^>]+>/, " ").gsub(/!\[[^\]]*\]\([^)]*\)/, " ")
      text = text.gsub(/\[([^\]]*)\]\([^)]*\)/, '\1').gsub(ResearchNotes::WIKI) { Regexp.last_match(4) || Regexp.last_match(2) }
      text.gsub(/^\s*>\s?\[![^\]]+\][+-]?/, " ").gsub(/[#*_>`|~\[\]]+/, " ").gsub(/\s+/, " ").strip
    end

    def add_search_index(notes, external)
      limit = (@cfg["search_text_limit"] || 6000).to_i
      entries = notes.map do |doc|
        papers = doc.data["paper_list"]
        {
          "url" => @site.baseurl.to_s + doc.url, "title" => doc.data["title"].to_s, "summary" => doc.data["summary"].to_s,
          "type" => doc.data["type"], "categories" => doc.data["categories"], "tags" => doc.data["tags"],
          "papers" => (papers + ResearchNotes.references(doc)).map { |p| [p["title"], ResearchNotes.as_list(p["authors"]).join(", "), p["venue"], p["text"]].compact.join(" ") },
          "text" => plain_text(doc.content)[0, limit]
        }
      end
      entries += external.map do |doc|
        { "url" => doc.data["external_url"].to_s, "title" => doc.data["title"].to_s, "summary" => doc.data["summary"].to_s,
          "type" => "external", "categories" => ResearchNotes.as_list(doc.data["categories"]),
          "tags" => ResearchNotes.as_list(doc.data["tags"]), "papers" => [], "text" => "" }
      end
      page = Jekyll::PageWithoutAFile.new(@site, @site.source, "notes", "search.json")
      page.data.merge!("layout" => nil, "sitemap" => false, "render_with_liquid" => false)
      page.content = JSON.generate({ "notes" => entries })
      @site.pages << page
    end

    # Drops attachment files that no published note uses.
    def protect_attachments(notes)
      return if ResearchNotes.preview?(@site)

      claimed = Hash.new { |h, k| h[k] = Set.new }
      notes.each do |doc|
        claimed["assets/notes"] << doc.data["note_slug"]
        sources = [ResearchNotes.strip_comments(doc.content), doc.data.dig("header", "image").to_s.then { |i| i.empty? ? "" : "/images/#{i}" },
                   doc.data.dig("header", "teaser").to_s.then { |i| i.empty? ? "" : "/images/#{i}" }]
        sources.join("\n").scan(%r{/(assets/notes|images/blog)/([^/\s)"'?#]+)/}) { |root, dir| claimed[root] << dir }
      end
      removed = 0
      @site.static_files.reject! do |file|
        rel = file.relative_path.sub(%r{\A/}, "")
        root = ResearchNotes::ATTACHMENT_ROOTS.find { |r| rel.start_with?("#{r}/") }
        next false unless root

        folder = rel.delete_prefix("#{root}/").split("/").first
        drop = rel.count("/") > root.count("/") + 1 ? !claimed[root].include?(folder) : false
        removed += 1 if drop
        drop
      end
      ResearchNotes.log(@site, "#{removed} attachment file#{removed == 1 ? "" : "s"} of unpublished notes left out.") if removed.positive?
    end
  end
end
