require "test_helper"

class ChapterTest < ActiveSupport::TestCase
  test "reading pages never exceed the immersive line limit" do
    book = Book.create!(title: "Test", author: "Writer")
    chapter = book.chapters.create!(
      position: 1,
      title: "One",
      content: (1..19).map { |number| "This is sentence #{number}." }.join(" ")
    )

    assert_equal 3, chapter.page_count
    assert_equal [ 8, 8, 3 ], (1..chapter.page_count).map { |page| chapter.lines_for(page).length }
  end
end
