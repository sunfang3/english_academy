class WordLookup < ApplicationRecord
  belongs_to :learner
  belongs_to :chapter

  validates :term, :normalized_term, :sentence, presence: true

  def explanation
    JSON.parse(explanation_data).with_indifferent_access
  rescue JSON::ParserError
    {}.with_indifferent_access
  end
end
