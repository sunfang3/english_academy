require "test_helper"

class Imports::EpubExtractorTest < ActiveSupport::TestCase
  include EpubTestFile

  test "extracts metadata and ordered readable chapters" do
    result = Imports::EpubExtractor.new(build_epub).call

    assert_equal "A Tiny Book", result[:title]
    assert_equal "Test Author", result[:author]
    assert_equal [ "Into the Wood", "The Hidden Door" ], result[:chapters].pluck(:title)
    assert_includes result[:chapters].first[:content], "remarkably curious"
  end

  test "rejects an invalid archive" do
    error = assert_raises(Imports::EpubExtractor::Error) do
      Imports::EpubExtractor.new("not a zip").call
    end
    assert_match(/could not be read/i, error.message)
  end
end
