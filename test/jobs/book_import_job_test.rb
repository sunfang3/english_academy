require "test_helper"

class BookImportJobTest < ActiveJob::TestCase
  include EpubTestFile
  include PdfTestFile

  test "turns an epub into reader chapters and companion lists" do
    learner = Learner.create!(session_token: SecureRandom.hex(16))
    book = learner.books.create!(
      title: "Uploading",
      author: "Unknown author",
      source_format: "epub",
      status: :processing
    )
    book.source_file.attach(
      io: StringIO.new(build_epub),
      filename: "tiny-book.epub",
      content_type: "application/epub+zip"
    )

    BookImportJob.perform_now(book.id)

    book.reload
    assert_predicate book, :ready?
    assert_equal "A Tiny Book", book.title
    assert_equal "Test Author", book.author
    assert_equal 2, book.chapters.count
    assert_operator book.total_words, :>, 20
    assert_kind_of Array, book.chapters.first.companion[:words]
  end

  test "turns a text-based pdf into a readable book" do
    learner = Learner.create!(session_token: SecureRandom.hex(16))
    book = learner.books.create!(
      title: "Uploading PDF",
      author: "Unknown author",
      source_format: "pdf",
      status: :processing
    )
    book.source_file.attach(
      io: StringIO.new(build_pdf),
      filename: "story.pdf",
      content_type: "application/pdf"
    )

    BookImportJob.perform_now(book.id)

    book.reload
    assert_predicate book, :ready?
    assert_equal "A PDF Story", book.title
    assert_equal "Chapter One", book.first_chapter.title
    assert_includes book.first_chapter.content, "remarkably curious"
  end
end
