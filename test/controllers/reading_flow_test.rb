require "test_helper"

class ReadingFlowTest < ActionDispatch::IntegrationTest
  setup do
    @book = Book.create!(title: "A Test Story", author: "A Writer", status: "ready")
    @chapter = @book.chapters.create!(
      position: 1,
      title: "The Beginning",
      content: (1..14).map { |number| "Sentence number #{number} is remarkable." }.join(" "),
      companion_data: { words: [ { term: "remarkable", meaning: "非凡的" } ] }.to_json
    )
    @book.update!(total_words: @chapter.content.split.size)
  end

  test "library starts an anonymous learner and shows ready books" do
    assert_difference("Learner.count", 1) { get root_path }

    assert_response :success
    assert_select "h1", "Good to see you, Reader."
    assert_select ".book-card", minimum: 1
    assert_select "a[href='#{reader_path(@chapter, page: 1)}']", text: /Begin reading/
  end

  test "reader renders at most eight lines and remembers the current page" do
    get reader_path(@chapter, page: 2)

    assert_response :success
    assert_select ".reading-line", maximum: Chapter::LINES_PER_PAGE
    assert_select ".chapter-label", text: /Page 2 of 2/

    learner = Learner.last
    progress = learner.reading_progresses.find_by!(book: @book)
    assert_equal 8, progress.line_offset
    assert_equal 100, progress.percentage

    get root_path
    assert_select "a[href='#{reader_path(@chapter, page: 2)}']", text: /Continue reading/
  end

  test "selected word explanation is persisted and reused" do
    assert_difference("WordLookup.count", 1) do
      post chapter_explanation_path(@chapter), params: {
        term: "remarkable",
        sentence: "Sentence number one is remarkable."
      }, as: :json
    end

    assert_response :success
    payload = response.parsed_body
    assert_equal "非凡的；引人注目的", payload["meaning"]
    assert_equal false, payload["cached"]

    assert_no_difference("WordLookup.count") do
      post chapter_explanation_path(@chapter), params: {
        term: "remarkable",
        sentence: "Sentence number one is remarkable."
      }, as: :json
    end
    assert_equal true, response.parsed_body["cached"]
  end
end
