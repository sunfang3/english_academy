class ReadersController < ApplicationController
  before_action :set_chapter

  def show
    @page = params.fetch(:page, 1).to_i.clamp(1, @chapter.page_count)
    @progress = current_learner.reading_progresses.find_or_initialize_by(book: @chapter.book)
    @progress.chapter = @chapter
    @progress.line_offset = (@page - 1) * Chapter::LINES_PER_PAGE
    @progress.percentage = progress_percentage
    @progress.last_read_at = Time.current
    @progress.save!

    render Views::Readers::Show.new(chapter: @chapter, page: @page, progress: @progress)
  end

  private

  def set_chapter
    @chapter = Chapter.includes(:book)
      .joins(:book)
      .where(books: { owner_id: [ nil, current_learner.id ] })
      .find(params[:chapter_id])
  end

  def progress_percentage
    book_chapters = @chapter.book.chapters.to_a
    completed_lines = book_chapters.take_while { |item| item.position < @chapter.position }.sum { |item| item.reading_lines.length }
    completed_lines += [ @page * Chapter::LINES_PER_PAGE, @chapter.reading_lines.length ].min
    total_lines = [ book_chapters.sum { |item| item.reading_lines.length }, 1 ].max
    ((completed_lines.to_f / total_lines) * 100).round.clamp(1, 100)
  end
end
