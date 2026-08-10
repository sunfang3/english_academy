class BooksController < ApplicationController
  MAX_FILE_SIZE = 25.megabytes
  ALLOWED_EXTENSIONS = %w[.epub .pdf].freeze

  def new
    @book = current_learner.books.new
    render Views::Books::New.new(book: @book)
  end

  def create
    @book = current_learner.books.new(
      title: provisional_title,
      author: params.dig(:book, :author).presence || "Unknown author",
      source_format: source_format,
      status: :processing,
      cover_color: %w[indigo forest rust].sample
    )

    validate_upload
    if @book.errors.empty? && @book.save
      @book.source_file.attach(upload)
      BookImportJob.perform_later(@book.id)
      redirect_to @book
    else
      render Views::Books::New.new(book: @book), status: :unprocessable_content
    end
  end

  def show
    @book = current_learner.books.includes(:chapters).find(params[:id])
    render Views::Books::Show.new(book: @book)
  end

  private

  def upload
    params.dig(:book, :source_file)
  end

  def source_format
    File.extname(upload&.original_filename.to_s).delete_prefix(".").downcase
  end

  def provisional_title
    supplied = params.dig(:book, :title).to_s.squish
    return supplied if supplied.present?

    File.basename(upload&.original_filename.to_s, ".*").tr("_-", " ").titleize.presence || "Imported book"
  end

  def validate_upload
    unless ActiveModel::Type::Boolean.new.cast(params.dig(:book, :rights_confirmed))
      @book.errors.add(:base, "Confirm that you have permission to use this file")
    end

    if upload.blank?
      @book.errors.add(:source_file, "Choose an EPUB or PDF file")
    elsif !ALLOWED_EXTENSIONS.include?(File.extname(upload.original_filename.to_s).downcase)
      @book.errors.add(:source_file, "must be an EPUB or PDF")
    elsif upload.size > MAX_FILE_SIZE
      @book.errors.add(:source_file, "must be smaller than 25 MB")
    end
  end
end
