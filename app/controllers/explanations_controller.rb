class ExplanationsController < ApplicationController
  MAX_TERM_LENGTH = 60
  MAX_SENTENCE_LENGTH = 500

  def create
    chapter = Chapter.joins(:book)
      .where(books: { owner_id: [ nil, current_learner.id ] })
      .find(params[:chapter_id])
    term = params.require(:term).to_s.strip.first(MAX_TERM_LENGTH)
    sentence = params.require(:sentence).to_s.squish.first(MAX_SENTENCE_LENGTH)
    normalized_term = term.downcase.gsub(/[^a-z'\-\s]/, "").squish

    if normalized_term.blank?
      return render json: { error: "Please select an English word or phrase." }, status: :unprocessable_content
    end

    lookup = current_learner.word_lookups.find_by(
      chapter:,
      normalized_term:,
      sentence:
    )
    cached = lookup.present?

    unless lookup
      result = Deepseek::WordExplainer.new(term:, sentence:).call
      lookup = current_learner.word_lookups.create!(
        chapter:,
        term:,
        normalized_term:,
        sentence:,
        explanation_data: result.except(:provider).to_json,
        provider: result.fetch(:provider)
      )
    end

    vocabulary_entry = lookup.vocabulary_entry
    render json: lookup.explanation.merge(
      term: lookup.term,
      cached:,
      lookup_id: lookup.id,
      saved: vocabulary_entry.present?,
      vocabulary_entry_id: vocabulary_entry&.id
    )
  rescue Deepseek::WordExplainer::Error => error
    render json: { error: error.message }, status: :bad_gateway
  end
end
