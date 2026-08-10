class VocabularyEntry < ApplicationRecord
  belongs_to :learner
  belongs_to :word_lookup

  validates :word_lookup_id, uniqueness: { scope: :learner_id }
  validate :word_lookup_belongs_to_learner

  private

  def word_lookup_belongs_to_learner
    return if learner.blank? || word_lookup.blank?
    return if word_lookup.learner_id == learner_id

    errors.add(:word_lookup, "must belong to the same learner")
  end
end
