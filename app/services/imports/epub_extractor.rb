require "zip"

module Imports
  class EpubExtractor
    Error = Class.new(StandardError)

    def initialize(bytes)
      @bytes = bytes
    end

    def call
      result = nil
      Zip::File.open_buffer(StringIO.new(@bytes)) do |archive|
        package_path = package_path_from(archive)
        package = xml(read_entry(archive, package_path))
        base_path = File.dirname(package_path)
        manifest = package.xpath("//manifest/item").index_by { |item| item["id"] }
        ordered_items = package.xpath("//spine/itemref").filter_map { |item| manifest[item["idref"]] }
        ordered_items = manifest.values if ordered_items.empty?

        chapters = ordered_items.filter_map.with_index do |item, index|
          next unless item["media-type"].to_s.match?(/html|xhtml/)

          path = clean_path(File.join(base_path, item["href"].to_s.split("#").first))
          chapter_from(read_entry(archive, path), index + 1)
        end

        raise Error, "The EPUB does not contain readable English chapters." if chapters.empty?

        result = {
          title: package.at_xpath("//metadata/title")&.text&.squish,
          author: package.at_xpath("//metadata/creator")&.text&.squish,
          chapters:
        }
      end
      result
    rescue Zip::Error, Nokogiri::XML::SyntaxError => error
      raise Error, "The EPUB could not be read: #{error.message}"
    end

    private

    def package_path_from(archive)
      container = xml(read_entry(archive, "META-INF/container.xml"))
      path = container.at_xpath("//rootfile")&.[]("full-path")
      raise Error, "The EPUB package manifest is missing." if path.blank?

      clean_path(path)
    end

    def chapter_from(markup, fallback_position)
      document = Nokogiri::HTML(markup)
      document.xpath("//script|//style|//nav|//svg").remove
      title = document.at_xpath("//h1|//h2|//h3")&.text&.squish
      blocks = document.xpath("//p|//blockquote|//li").map { |node| node.text.squish }.reject(&:blank?)
      blocks = [ document.at_xpath("//body")&.text.to_s.squish ] if blocks.empty?
      content = blocks.join("\n")
      return if content.scan(/[[:alpha:]']+/).length < 12

      { title: title.presence || "Part #{fallback_position}", content: }
    end

    def read_entry(archive, path)
      entry = archive.find_entry(clean_path(path))
      raise Error, "The EPUB is missing #{path}." unless entry
      raise Error, "An EPUB section is unexpectedly large." if entry.size > 8.megabytes

      entry.get_input_stream.read.force_encoding("UTF-8").scrub
    end

    def clean_path(path)
      normalized = Pathname.new(path.to_s).cleanpath.to_s.sub(%r{\A/+}, "")
      raise Error, "The EPUB contains an unsafe file path." if normalized.start_with?("../")

      normalized
    end

    def xml(source)
      Nokogiri::XML(source) { |config| config.strict.nonet }
        .tap(&:remove_namespaces!)
    end
  end
end
