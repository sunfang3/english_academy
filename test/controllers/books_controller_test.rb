require "test_helper"

class BooksControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include EpubTestFile

  test "learner can submit an epub for private background processing" do
    file = Tempfile.new([ "tiny", ".epub" ])
    file.binmode
    file.write(build_epub)
    file.rewind
    upload = Rack::Test::UploadedFile.new(file.path, "application/epub+zip", original_filename: "tiny.epub")

    assert_enqueued_with(job: BookImportJob) do
      post books_path, params: {
        book: { source_file: upload, rights_confirmed: "1" }
      }
    end

    book = Book.order(:id).last
    assert_redirected_to book_path(book)
    assert_predicate book, :processing?
    assert_not_nil book.owner
    assert_predicate book.source_file, :attached?
  ensure
    file&.close!
  end

  test "rejects unsupported files and missing permission" do
    file = Tempfile.new([ "notes", ".txt" ])
    upload = Rack::Test::UploadedFile.new(file.path, "text/plain", original_filename: "notes.txt")

    assert_no_difference("Book.count") do
      post books_path, params: { book: { source_file: upload } }
    end

    assert_response :unprocessable_content
    assert_select ".form-errors", text: /permission.*EPUB or PDF/im
  ensure
    file&.close!
  end
end
