class Book < ApplicationRecord
  belongs_to :owner, class_name: "Learner", optional: true, inverse_of: :books
  has_many :chapters, -> { order(:position) }, dependent: :destroy
  has_many :reading_progresses, dependent: :destroy
  has_one_attached :source_file

  validates :title, :author, :status, presence: true

  enum :status, { processing: "processing", ready: "ready", failed: "failed" }, validate: true

  def first_chapter
    chapters.first
  end
end
