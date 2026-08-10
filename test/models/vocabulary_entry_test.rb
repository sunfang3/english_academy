require "test_helper"

class VocabularyEntryTest < ActiveSupport::TestCase
  setup do
    @learner = Learner.create!(session_token: SecureRandom.hex(24))
    @other_learner = Learner.create!(session_token: SecureRandom.hex(24))
    @book = Book.create!(title: "A Test Story", author: "A Writer", status: "ready")
    @chapter = @book.chapters.create!(
      position: 1,
      title: "The Beginning",
      content: "A striking moment felt remarkable."
    )
    @lookup = create_lookup(learner: @learner)
  end

  test "belongs to the learner who made the lookup" do
    entry = VocabularyEntry.new(learner: @learner, word_lookup: @lookup)

    assert_predicate entry, :valid?
    assert_equal @learner, entry.learner
    assert_equal @lookup, entry.word_lookup
  end

  test "does not save the same lookup twice for one learner" do
    VocabularyEntry.create!(learner: @learner, word_lookup: @lookup)
    duplicate = VocabularyEntry.new(learner: @learner, word_lookup: @lookup)

    assert_not duplicate.valid?
    assert_predicate duplicate.errors[:word_lookup_id], :present?
  end

  test "rejects a lookup owned by another learner" do
    entry = VocabularyEntry.new(learner: @other_learner, word_lookup: @lookup)

    assert_not entry.valid?
    assert_predicate entry.errors, :any?
  end

  test "is removed with its learner" do
    VocabularyEntry.create!(learner: @learner, word_lookup: @lookup)

    assert_difference("VocabularyEntry.count", -1) { @learner.destroy! }
  end

  private

  def create_lookup(learner:)
    learner.word_lookups.create!(
      chapter: @chapter,
      term: "remarkable",
      normalized_term: "remarkable",
      sentence: "A striking moment felt remarkable.",
      explanation_data: {
        meaning: "非凡的；引人注目的",
        pronunciation: "/rɪˈmɑːrkəbəl/",
        part_of_speech: "adjective",
        simple_english: "unusual or special",
        note: "常用于形容值得注意的事物。"
      }.to_json,
      provider: "demo"
    )
  end
end
