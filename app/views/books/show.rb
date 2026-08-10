# frozen_string_literal: true

class Views::Books::Show < Views::Base
  def initialize(book:)
    @book = book
  end

  def view_template
    main(class: "processing-page") do
      a(href: root_path, class: "import-back") { "← Back to your shelf" }
      section(
        class: "processing-card",
        data: @book.processing? ? { controller: "status-poll", status_poll_url_value: book_path(@book) } : nil
      ) do
        if @book.processing?
          div(class: "processing-orbit") { span; i; b }
          p(class: "eyebrow") { "DEEPSEEK V4 FLASH IS READING" }
          h1 { "Preparing #{@book.title}" }
          p { "We’re finding the chapter structure and building a focused checklist of useful words, phrases, and idioms." }
          ol(class: "processing-steps") do
            li(class: "done") { span { "✓" }; plain " File safely imported" }
            li(class: "active") { span { "2" }; plain " Separating chapters and reading the text" }
            li { span { "3" }; plain " Preparing chapter companions" }
          end
          a(href: book_path(@book), class: "refresh-status") { "Check progress" }
        elsif @book.ready?
          div(class: "ready-mark") { "✓" }
          p(class: "eyebrow") { "YOUR BOOK IS READY" }
          h1 { @book.title }
          p { "#{@book.chapters.count} chapters · #{@book.total_words} words · companion checklists prepared" }
          a(href: reader_path(@book.first_chapter), class: "submit-import") do
            plain "Begin reading"
            span { "→" }
          end
        else
          div(class: "failed-mark") { "!" }
          p(class: "eyebrow") { "IMPORT NEEDS ATTENTION" }
          h1 { "We couldn’t prepare this book" }
          p { @book.processing_error.presence || "The file could not be read." }
          a(href: new_book_path, class: "refresh-status") { "Try another file" }
        end
      end
    end
  end
end
