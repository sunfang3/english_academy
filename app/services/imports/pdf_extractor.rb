require "pdf-reader"

module Imports
  class PdfExtractor
    Error = Class.new(StandardError)

    def initialize(bytes)
      @bytes = bytes
    end

    def call
      reader = PDF::Reader.new(StringIO.new(@bytes))
      pages = reader.pages.map { |page| page.text.to_s.gsub(/[ \t]+/, " ").strip }.reject(&:blank?)
      raise Error, "The PDF has no selectable text. Scanned PDFs need OCR before import." if pages.empty?

      {
        title: reader.info[:Title].to_s.squish.presence,
        author: reader.info[:Author].to_s.squish.presence,
        chapters: chapter_groups(pages)
      }
    rescue PDF::Reader::MalformedPDFError, PDF::Reader::UnsupportedFeatureError => error
      raise Error, "The PDF could not be read: #{error.message}"
    end

    private

    def chapter_groups(pages)
      sections = []
      current = nil
      found_heading = false

      pages.each do |page|
        heading = page.lines.map(&:strip).find { |line| line.match?(/\A(?:chapter|part)\s+(?:[\divxlcdm]+|one|two|three|four|five)\b/i) }
        heading ||= page.first(240)[/(?:\A|\s)((?:chapter|part)\s+(?:[\divxlcdm]+|one|two|three|four|five)\b)/i, 1]
        if heading
          found_heading = true
          sections << current if current
          current = { title: heading.titleize, content: page }
        elsif current
          current[:content] = "#{current[:content]}\n#{page}"
        else
          current = { title: "Part 1", content: page }
        end
      end
      sections << current if current

      return sections if found_heading

      pages.each_slice(8).with_index.map do |page_group, index|
        { title: "Part #{index + 1}", content: page_group.join("\n") }
      end
    end
  end
end
