class ReadingProgress < ApplicationRecord
  belongs_to :learner
  belongs_to :book
  belongs_to :chapter

  validates :percentage, inclusion: { in: 0..100 }
  validates :learner_id, uniqueness: { scope: :book_id }
end
