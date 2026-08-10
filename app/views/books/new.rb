# frozen_string_literal: true

class Views::Books::New < Views::Base
  def initialize(book:)
    @book = book
  end

  def view_template
    main(class: "import-page") do
      a(href: root_path, class: "import-back") { "← Back to your shelf" }
      section(class: "import-card") do
        div(class: "import-intro") do
          span(class: "import-glyph") { "↥" }
          p(class: "eyebrow") { "ADD TO YOUR LIBRARY" }
          h1 { "Import an English book" }
          p { "Luma will separate it into chapters and prepare words, phrases, and idioms before you read." }
        end

        if @book.errors.any?
          div(class: "form-errors", role: "alert") do
            strong { "Please check your book" }
            ul { @book.errors.full_messages.each { |message| li { message } } }
          end
        end

        form(action: books_path, method: "post", enctype: "multipart/form-data", class: "import-form") do
          input(type: "hidden", name: "authenticity_token", value: form_authenticity_token)
          label do
            span { "Book file" }
            div(class: "file-drop") do
              strong { "Choose an EPUB or text-based PDF" }
              small { "Up to 25 MB · scanned PDFs need OCR" }
              input(type: "file", name: "book[source_file]", accept: ".epub,.pdf,application/epub+zip,application/pdf", required: true)
            end
          end
          div(class: "field-row") do
            label do
              span { "Title (optional)" }
              input(type: "text", name: "book[title]", value: @book.title == "Imported book" ? nil : @book.title, placeholder: "Read from the file when blank")
            end
            label do
              span { "Author (optional)" }
              input(type: "text", name: "book[author]", value: @book.author == "Unknown author" ? nil : @book.author, placeholder: "Read from the file when blank")
            end
          end
          label(class: "rights-check") do
            input(type: "checkbox", name: "book[rights_confirmed]", value: "1", required: true)
            span { "I own this file or have permission to use it for personal study." }
          end
          button(type: "submit", class: "submit-import") do
            plain "Prepare my book"
            span { "→" }
          end
        end
      end
      p(class: "privacy-note") { "Your imported book stays in your private learner library." }
    end
  end
end
