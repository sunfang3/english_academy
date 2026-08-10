class Chapter < ApplicationRecord
  LINES_PER_PAGE = 8

  belongs_to :book
  has_many :reading_progresses, dependent: :destroy
  has_many :word_lookups, dependent: :destroy

  validates :title, :content, presence: true
  validates :position, numericality: { only_integer: true, greater_than: 0 }

  def reading_lines
    content.split(/\n+/).flat_map do |paragraph|
      paragraph.strip.scan(/.*?(?:[.!?](?:[”’"'])?(?=\s|$)|$)/).map(&:strip)
    end.reject(&:blank?)
  end

  def page_count
    [ (reading_lines.length.to_f / LINES_PER_PAGE).ceil, 1 ].max
  end

  def lines_for(page)
    reading_lines.slice((page - 1) * LINES_PER_PAGE, LINES_PER_PAGE) || []
  end

  def companion
    JSON.parse(companion_data).with_indifferent_access
  rescue JSON::ParserError
    {}.with_indifferent_access
  end
end
