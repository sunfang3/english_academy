# frozen_string_literal: true

class Views::Readers::Show < Views::Base
  def initialize(chapter:, page:, progress:)
    @chapter = chapter
    @book = chapter.book
    @page = page
    @progress = progress
    @lines = chapter.lines_for(page)
  end

  def view_template
    div(
      class: "reader-page",
      data: {
        controller: "immersive-reader",
        immersive_reader_explanation_url_value: chapter_explanation_path(@chapter),
        immersive_reader_vocabulary_url_value: vocabulary_entries_path
      }
    ) do
      render_header
      main(class: "reader-main") do
        render_chapter_rail
        render_reading_stage
        render_companion
      end
      render_explanation_popover
    end
  end

  private

  def render_header
    header(class: "reader-header") do
      a(href: root_path, class: "reader-home", aria_label: "Back to library") { "←" }
      div(class: "reader-book-title") do
        span { @book.title }
        small { "#{@book.author} · Chapter #{@chapter.position} of #{@book.chapters.count}" }
      end
      div(class: "reader-tools") do
        a(href: vocabulary_entries_path, class: "reader-words-link") { "My words" }
        button(type: "button", data: { action: "immersive-reader#decreaseText" }, aria_label: "Decrease text size") { "A−" }
        button(type: "button", data: { action: "immersive-reader#increaseText" }, aria_label: "Increase text size") { "A+" }
        span(class: "reader-percent") { "#{@progress.percentage}%" }
      end
      div(class: "reader-progress-line") { span(style: "width: #{@progress.percentage}%") }
    end
  end

  def render_chapter_rail
    aside(class: "chapter-rail") do
      p(class: "eyebrow") { "CHAPTERS" }
      ol do
        @book.chapters.each do |chapter|
          li(class: chapter == @chapter ? "current" : nil) do
            a(href: reader_path(chapter)) do
              span { chapter.position.to_s.rjust(2, "0") }
              div do
                strong { chapter.title }
                small { chapter == @chapter ? "Reading now" : "Open chapter" }
              end
            end
          end
        end
      end
    end
  end

  def render_reading_stage
    section(class: "reading-stage") do
      div(class: "chapter-label") do
        span { "CHAPTER #{@chapter.position}" }
        i
        small { "Page #{@page} of #{@chapter.page_count}" }
      end
      h1 { @chapter.title }
      p(class: "selection-hint") do
        span { "↖" }
        plain " Select any unfamiliar word or phrase for a quick explanation"
      end

      article(
        class: "reading-paper",
        data: {
          immersive_reader_target: "paper",
          action: "mouseup->immersive-reader#explainSelection touchend->immersive-reader#explainSelection"
        }
      ) do
        @lines.each_with_index do |line, index|
          p(class: "reading-line", data: { line_number: ((@page - 1) * Chapter::LINES_PER_PAGE) + index + 1 }) { line }
        end
      end

      nav(class: "page-navigation", aria_label: "Reader pages") do
        if previous_destination
          a(href: previous_destination, class: "page-link previous") do
            span { "←" }
            div { small { "PREVIOUS" }; strong { previous_label } }
          end
        else
          span
        end
        span(class: "page-dots") do
          [ @page - 1, @page, @page + 1 ].select { |number| number.between?(1, @chapter.page_count) }.each do |number|
            i(class: number == @page ? "active" : nil)
          end
        end
        if next_destination
          a(href: next_destination, class: "page-link next") do
            div { small { "NEXT" }; strong { next_label } }
            span { "→" }
          end
        else
          a(href: root_path, class: "page-link next") do
            div { small { "CHAPTER COMPLETE" }; strong { "Back to your shelf" } }
            span { "✓" }
          end
        end
      end
    end
  end

  def render_companion
    items = Array(@chapter.companion[:words]).first(3)
    aside(class: "companion-rail") do
      div(class: "companion-heading") do
        span { "✦" }
        div { strong { "Chapter companion" }; small { "Notice, then return to the story" } }
      end
      if items.any?
        div(class: "companion-list") do
          items.each do |item|
            div(class: "companion-item") do
              strong { item["term"] || item[:term] }
              p { item["meaning"] || item[:meaning] }
            end
          end
        end
      end
      div(class: "companion-tip") do
        span { "☼" }
        p { "Eight lines at a time keeps the page calm and your attention inside the story." }
      end
    end
  end

  def render_explanation_popover
    div(
      class: "word-popover",
      hidden: true,
      role: "dialog",
      aria_live: "polite",
      data: { immersive_reader_target: "popover" }
    ) do
      div(class: "popover-top") do
        div do
          span(class: "popover-label") { "IN THIS SENTENCE" }
          h2(data: { immersive_reader_target: "term" })
        end
        button(type: "button", data: { action: "immersive-reader#closePopover" }, aria_label: "Close explanation") { "×" }
      end
      div(class: "popover-body", data: { immersive_reader_target: "result" }) do
        div(class: "explanation-loading") { span; plain " Finding the meaning in context…" }
      end
    end
  end

  def previous_destination
    return reader_path(@chapter, page: @page - 1) if @page > 1
    previous_chapter = @book.chapters.find { |item| item.position == @chapter.position - 1 }
    reader_path(previous_chapter, page: previous_chapter.page_count) if previous_chapter
  end

  def next_destination
    return reader_path(@chapter, page: @page + 1) if @page < @chapter.page_count
    next_chapter = @book.chapters.find { |item| item.position == @chapter.position + 1 }
    reader_path(next_chapter) if next_chapter
  end

  def previous_label
    @page > 1 ? "Earlier lines" : "Previous chapter"
  end

  def next_label
    @page < @chapter.page_count ? "Keep reading" : "Next chapter"
  end
end
