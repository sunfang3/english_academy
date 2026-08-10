require "zip"

module EpubTestFile
  def build_epub(title: "A Tiny Book", author: "Test Author")
    Zip::OutputStream.write_buffer do |archive|
      archive.put_next_entry("META-INF/container.xml")
      archive.write(<<~XML)
        <?xml version="1.0"?>
        <container xmlns="urn:oasis:names:tc:opendocument:xmlns:container" version="1.0">
          <rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles>
        </container>
      XML

      archive.put_next_entry("OEBPS/content.opf")
      archive.write(<<~XML)
        <?xml version="1.0" encoding="UTF-8"?>
        <package xmlns="http://www.idpf.org/2007/opf" version="3.0">
          <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
            <dc:title>#{title}</dc:title><dc:creator>#{author}</dc:creator>
          </metadata>
          <manifest>
            <item id="one" href="chapter-one.xhtml" media-type="application/xhtml+xml"/>
            <item id="two" href="chapter-two.xhtml" media-type="application/xhtml+xml"/>
          </manifest>
          <spine><itemref idref="one"/><itemref idref="two"/></spine>
        </package>
      XML

      archive.put_next_entry("OEBPS/chapter-one.xhtml")
      archive.write(<<~HTML)
        <html><body><h1>Into the Wood</h1>
        <p>Alice was beginning to feel remarkably curious about the narrow path ahead.</p>
        <p>At once she followed it, even though the evening was growing dark.</p></body></html>
      HTML

      archive.put_next_entry("OEBPS/chapter-two.xhtml")
      archive.write(<<~HTML)
        <html><body><h1>The Hidden Door</h1>
        <p>Fortunately, a small golden light appeared between the ancient trees.</p>
        <p>She made out the shape of a door and listened anxiously for a sound.</p></body></html>
      HTML
    end.string
  end
end

module PdfTestFile
  def build_pdf
    stream = "BT /F1 18 Tf 72 720 Td (CHAPTER ONE) Tj 0 -30 Td (Alice was remarkably curious about the hidden garden.) Tj ET"
    objects = [
      "<< /Type /Catalog /Pages 2 0 R >>",
      "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
      "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>",
      "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
      "<< /Length #{stream.bytesize} >>\nstream\n#{stream}\nendstream",
      "<< /Title (A PDF Story) /Author (PDF Author) >>"
    ]

    pdf = +"%PDF-1.4\n"
    offsets = [ 0 ]
    objects.each_with_index do |object, index|
      offsets << pdf.bytesize
      pdf << "#{index + 1} 0 obj\n#{object}\nendobj\n"
    end
    xref_offset = pdf.bytesize
    pdf << "xref\n0 #{objects.length + 1}\n"
    pdf << "0000000000 65535 f \n"
    offsets.drop(1).each { |offset| pdf << format("%010d 00000 n \n", offset) }
    pdf << "trailer\n<< /Size #{objects.length + 1} /Root 1 0 R /Info 6 0 R >>\n"
    pdf << "startxref\n#{xref_offset}\n%%EOF\n"
    pdf
  end
end
