# frozen_string_literal: true

class Views::Pages::Home < Views::Base
  def initialize(books:, progress_by_book:)
    @books = books
    @progress_by_book = progress_by_book
  end

  def view_template
    render_site_header

    main(class: "library-page") do
      section(class: "welcome-band") do
        div do
          p(class: "eyebrow") { "YOUR READING SPACE" }
          h1 { "Good to see you, Reader." }
          p(class: "welcome-copy") { "Small pages. Clear help. One good story at a time." }
        end
        div(class: "week-card") do
          span(class: "week-icon") { "✦" }
          div do
            strong { "3 day rhythm" }
            small { "Keep a gentle streak" }
          end
        end
      end

      section(class: "library-section") do
        div(class: "section-heading") do
          div do
            p(class: "eyebrow") { "CONTINUE READING" }
            h2 { "Your shelf" }
          end
          a(class: "import-button", href: new_book_path) do
            span { "+" }
            plain " Import a book"
          end
        end

        if @books.any?
          div(class: "book-grid") { @books.each { |book| render_book(book) } }
        else
          div(class: "empty-shelf") do
            div(class: "empty-glyph") { "Aa" }
            h3 { "Your shelf is waiting" }
            p { "Run bin/rails db:seed to add the sample novel, then begin reading." }
          end
        end
      end

      section(class: "daily-note") do
        span(class: "note-mark") { "“" }
        div do
          p(class: "eyebrow") { "A NOTE FOR TODAY" }
          blockquote { "You do not need to understand every word to understand the story." }
          p { "Mark what slows you down. Keep moving when the meaning is clear." }
        end
      end
    end
  end

  private

  def render_site_header
    header(class: "site-header") do
      a(href: root_path, class: "brand") do
        span(class: "brand-mark") { "L" }
        span do
          strong { "Luma" }
          small { "READ ENGLISH BRAVELY" }
        end
      end
      nav(class: "site-nav", aria_label: "Primary navigation") do
        a(href: root_path, class: "active") { "Library" }
        a(href: "#", aria_disabled: "true") { "My words" }
        a(href: "#", aria_disabled: "true") { "Progress" }
      end
      div(class: "profile-chip") do
        span { "R" }
        div do
          strong { "Reader" }
          small { "Growing steadily" }
        end
      end
    end
  end

  def render_book(book)
    progress = @progress_by_book[book.id]
    chapter = progress&.chapter || book.first_chapter
    return unless chapter

    percentage = progress&.percentage || 0
    page = progress ? (progress.line_offset / Chapter::LINES_PER_PAGE) + 1 : 1

    article(class: "book-card") do
      div(class: "book-cover cover-#{book.cover_color}") do
        span(class: "cover-kicker") { "A STORY IN ENGLISH" }
        strong { book.title }
        i { "✦" }
        small { book.author.upcase }
      end
      div(class: "book-details") do
        div do
          span(class: "status-pill") { percentage.positive? ? "IN PROGRESS" : "READY TO READ" }
          h3 { book.title }
          p { "#{book.author} · #{book.chapters.count} chapters" }
        end
        div(class: "book-progress") do
          div(class: "progress-label") do
            span { percentage.positive? ? "Chapter #{chapter.position}" : "Not started" }
            strong { "#{percentage}%" }
          end
          div(class: "progress-track") { span(style: "width: #{percentage}%") }
        end
        a(href: reader_path(chapter, page:), class: "read-button") do
          plain percentage.positive? ? "Continue reading" : "Begin reading"
          span { "→" }
        end
      end
    end
  end
end
