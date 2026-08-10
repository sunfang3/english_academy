require "test_helper"

class VocabularyEntriesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @book = Book.create!(title: "A Test Story", author: "A Writer", status: "ready")
    @chapter = @book.chapters.create!(
      position: 1,
      title: "The Beginning",
      content: "A striking moment felt remarkable."
    )

    get root_path
    @learner = Learner.order(:id).last
  end

  test "creates a saved word and treats a repeated request as idempotent" do
    lookup = create_lookup(learner: @learner)

    assert_difference("VocabularyEntry.count", 1) do
      post vocabulary_entries_path, params: { word_lookup_id: lookup.id }, as: :json
    end

    assert_response :success
    first_payload = response.parsed_body
    assert_equal true, first_payload["saved"]
    assert_predicate first_payload["vocabulary_entry_id"], :present?

    assert_no_difference("VocabularyEntry.count") do
      post vocabulary_entries_path, params: { word_lookup_id: lookup.id }, as: :json
    end

    assert_response :success
    assert_equal first_payload["vocabulary_entry_id"], response.parsed_body["vocabulary_entry_id"]
  end

  test "destroys a saved word" do
    lookup = create_lookup(learner: @learner)
    entry = VocabularyEntry.create!(learner: @learner, word_lookup: lookup)

    assert_difference("VocabularyEntry.count", -1) do
      delete vocabulary_entry_path(entry), as: :json
    end

    assert_response :success
    assert_equal false, response.parsed_body["saved"]
  end

  test "cannot save or destroy another learner's words" do
    other_learner = Learner.create!(session_token: SecureRandom.hex(24))
    other_lookup = create_lookup(learner: other_learner, term: "privateword")
    other_entry = VocabularyEntry.create!(learner: other_learner, word_lookup: other_lookup)

    assert_no_difference("VocabularyEntry.count") do
      post vocabulary_entries_path, params: { word_lookup_id: other_lookup.id }, as: :json
    end
    assert_response :not_found

    assert_no_difference("VocabularyEntry.count") do
      delete vocabulary_entry_path(other_entry), as: :json
    end
    assert_response :not_found
    assert_predicate other_entry.reload, :persisted?
  end

  test "index shows only the current learner's words with explanation context and source" do
    own_lookup = create_lookup(learner: @learner)
    VocabularyEntry.create!(learner: @learner, word_lookup: own_lookup)

    other_learner = Learner.create!(session_token: SecureRandom.hex(24))
    other_lookup = create_lookup(
      learner: other_learner,
      term: "privateword",
      sentence: "This privateword belongs to someone else.",
      meaning: "不应显示"
    )
    VocabularyEntry.create!(learner: other_learner, word_lookup: other_lookup)

    get vocabulary_entries_path

    assert_response :success
    assert_includes response.body, "remarkable"
    assert_includes response.body, "非凡的；引人注目的"
    assert_includes response.body, "A striking moment felt remarkable."
    assert_includes response.body, @book.title
    assert_includes response.body, @chapter.title
    assert_not_includes response.body, "privateword"
    assert_not_includes response.body, "不应显示"
  end

  test "index search filters the current learner's saved words" do
    remarkable = create_lookup(learner: @learner)
    ordinary = create_lookup(
      learner: @learner,
      term: "ordinary",
      sentence: "It was an ordinary afternoon.",
      meaning: "普通的"
    )
    VocabularyEntry.create!(learner: @learner, word_lookup: remarkable)
    VocabularyEntry.create!(learner: @learner, word_lookup: ordinary)

    get vocabulary_entries_path, params: { q: "remark" }

    assert_response :success
    assert_includes response.body, "remarkable"
    assert_not_includes response.body, "ordinary"
  end

  private

  def create_lookup(
    learner:,
    term: "remarkable",
    sentence: "A striking moment felt remarkable.",
    meaning: "非凡的；引人注目的"
  )
    learner.word_lookups.create!(
      chapter: @chapter,
      term:,
      normalized_term: term.downcase,
      sentence:,
      explanation_data: {
        meaning:,
        pronunciation: "/rɪˈmɑːrkəbəl/",
        part_of_speech: "adjective",
        simple_english: "unusual or special",
        note: "常用于形容值得注意的事物。"
      }.to_json,
      provider: "demo"
    )
  end
end
