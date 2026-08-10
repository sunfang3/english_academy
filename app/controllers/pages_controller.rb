class PagesController < ApplicationController
  def home
    books = Book.includes(:chapters)
      .where(status: "ready", owner_id: [ nil, current_learner.id ])
      .order(created_at: :desc)
    progress_by_book = current_learner.reading_progresses.index_by(&:book_id)
    render Views::Pages::Home.new(books:, progress_by_book:)
  end
end
