class BookImportJob < ApplicationJob
  queue_as :default

  def perform(book_id)
    book = Book.find(book_id)
    extracted = extractor_for(book).new(book.source_file.download).call

    Book.transaction do
      book.chapters.destroy_all
      extracted.fetch(:chapters).each_with_index do |chapter_data, index|
        companion = Deepseek::ChapterCompanion.new(
          title: chapter_data.fetch(:title),
          content: chapter_data.fetch(:content)
        ).call
        book.chapters.create!(
          position: index + 1,
          title: chapter_data.fetch(:title).first(180),
          content: chapter_data.fetch(:content),
          companion_data: companion.to_json
        )
      end

      book.update!(
        title: extracted[:title].presence || book.title,
        author: extracted[:author].presence || book.author,
        total_words: book.chapters.sum { |chapter| chapter.content.scan(/[[:alpha:]']+/).length },
        status: :ready,
        processing_error: nil
      )
    end
  rescue Imports::EpubExtractor::Error, Imports::PdfExtractor::Error, Deepseek::ChapterCompanion::Error, ActiveRecord::RecordInvalid => error
    book&.update!(status: :failed, processing_error: error.message.first(500))
  end

  private

  def extractor_for(book)
    case book.source_format
    when "epub" then Imports::EpubExtractor
    when "pdf" then Imports::PdfExtractor
    else raise Imports::EpubExtractor::Error, "Unsupported book format."
    end
  end
end
