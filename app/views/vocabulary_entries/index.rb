# frozen_string_literal: true

class Views::VocabularyEntries::Index < Views::Base
  def initialize(vocabulary_entries:, query:)
    @vocabulary_entries = vocabulary_entries
    @query = query
  end

  def view_template
    render_site_header

    main(class: "words-page") do
      section(class: "words-intro") do
        div do
          p(class: "eyebrow") { "YOUR PERSONAL WORD LIST" }
          h1 { "My Words" }
          p { "Keep the words worth returning to, together with the sentence where you found them." }
        end
        span(class: "words-count") { count_label }
      end

      render_search

      if @vocabulary_entries.any?
        section(class: "words-list", aria_label: "Saved words") do
          @vocabulary_entries.each { |entry| render_entry(entry) }
        end
      else
        render_empty_state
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
        a(href: root_path) { "Library" }
        a(href: vocabulary_entries_path, class: "active", aria_current: "page") { "My words" }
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

  def render_search
    form(action: vocabulary_entries_path, method: "get", class: "words-search", role: "search") do
      label(for: "word-search") { "Search My Words" }
      div do
        span(aria_hidden: "true") { "⌕" }
        input(
          id: "word-search",
          type: "search",
          name: "q",
          value: @query,
          placeholder: "Search a word, meaning, or sentence"
        )
      end
      button(type: "submit") { "Search" }
      a(href: vocabulary_entries_path, class: "clear-word-search", hidden: @query.blank?) { "Clear" }
    end
  end

  def render_entry(entry)
    lookup = entry.word_lookup
    explanation = lookup.explanation

    article(class: "word-entry") do
      header(class: "word-entry-heading") do
        div do
          h2 { lookup.term }
          p(class: "word-entry-meta") do
            span { explanation[:pronunciation] }
            span { explanation[:part_of_speech] }
          end
        end
        render_remove_form(entry, lookup.term)
      end

      div(class: "word-entry-meaning") do
        strong { explanation[:meaning].presence || "Meaning unavailable" }
        if explanation[:simple_english].present?
          p do
            small { "SIMPLE ENGLISH" }
            plain explanation[:simple_english]
          end
        end
      end

      blockquote(class: "word-entry-sentence") { "“#{lookup.sentence}”" }

      footer(class: "word-entry-source") do
        div do
          span { lookup.chapter.book.title }
          small do
            plain "Chapter #{lookup.chapter.position} · #{lookup.chapter.title} · Saved #{saved_date(entry)}"
          end
        end
        a(href: reader_path(lookup.chapter)) { "Return to reading →" }
      end
    end
  end

  def render_remove_form(entry, term)
    form(
      action: vocabulary_entry_path(entry),
      method: "post",
      class: "remove-word-form",
      data: { turbo_confirm: "Remove #{term} from My Words?" }
    ) do
      input(type: "hidden", name: "authenticity_token", value: form_authenticity_token)
      input(type: "hidden", name: "_method", value: "delete")
      button(
        type: "submit",
        aria_label: "Remove #{term} from My Words"
      ) { "Remove" }
    end
  end

  def render_empty_state
    section(class: "words-empty") do
      div(class: "words-empty-mark") { @query.present? ? "⌕" : "Aa" }
      h2 { @query.present? ? "No matching words" : "Your word list is ready" }
      p do
        plain @query.present? ?
          "Try a different search, or clear it to see every saved word." :
          "While reading, select a word and choose “Save to My Words” on its explanation card."
      end
      a(href: @query.present? ? vocabulary_entries_path : root_path) do
        plain @query.present? ? "Clear search" : "Choose a book"
        span { "→" }
      end
    end
  end

  def count_label
    count = @vocabulary_entries.size
    "#{count} saved #{"word".pluralize(count)}"
  end

  def saved_date(entry)
    Time.zone.parse(entry.created_at.to_s).strftime("%b %-d, %Y")
  end
end
