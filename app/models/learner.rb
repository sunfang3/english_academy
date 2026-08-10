class Learner < ApplicationRecord
  has_many :reading_progresses, dependent: :destroy
  has_many :word_lookups, dependent: :destroy
  has_many :vocabulary_entries, dependent: :destroy
  has_many :books, foreign_key: :owner_id, dependent: :destroy, inverse_of: :owner

  validates :session_token, presence: true, uniqueness: true
end
