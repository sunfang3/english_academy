class VocabularyEntriesController < ApplicationController
  MAX_QUERY_LENGTH = 80

  def index
    query = params[:q].to_s.squish.first(MAX_QUERY_LENGTH)
    vocabulary_entries = current_learner.vocabulary_entries
      .includes(word_lookup: { chapter: :book })
      .order(created_at: :desc)

    if query.present?
      pattern = "%#{ActiveRecord::Base.sanitize_sql_like(query)}%"
      vocabulary_entries = vocabulary_entries
        .references(:word_lookup)
        .where(
          "word_lookups.term LIKE :pattern OR word_lookups.sentence LIKE :pattern OR word_lookups.explanation_data LIKE :pattern",
          pattern:
        )
    end

    render Views::VocabularyEntries::Index.new(vocabulary_entries:, query:)
  end

  def create
    lookup = current_learner.word_lookups.find(params.require(:word_lookup_id))
    entry = find_or_create_entry(lookup)

    respond_to do |format|
      format.json { render json: vocabulary_state(entry), status: :ok }
      format.html { redirect_to vocabulary_entries_path }
    end
  end

  def destroy
    entry = current_learner.vocabulary_entries.find(params[:id])
    entry.destroy!

    respond_to do |format|
      format.json { render json: { saved: false } }
      format.html { redirect_to vocabulary_entries_path, status: :see_other }
    end
  end

  private

  def find_or_create_entry(lookup)
    current_learner.vocabulary_entries.find_or_create_by!(word_lookup: lookup)
  rescue ActiveRecord::RecordNotUnique
    current_learner.vocabulary_entries.find_by!(word_lookup: lookup)
  end

  def vocabulary_state(entry)
    { saved: true, vocabulary_entry_id: entry.id }
  end
end
