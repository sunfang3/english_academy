require "test_helper"

class Imports::PdfExtractorTest < ActiveSupport::TestCase
  include PdfTestFile

  test "extracts metadata and selectable chapter text" do
    result = Imports::PdfExtractor.new(build_pdf).call

    assert_equal "A PDF Story", result[:title]
    assert_equal "PDF Author", result[:author]
    assert_equal 1, result[:chapters].length
    assert_equal "Chapter One", result[:chapters].first[:title]
    assert_includes result[:chapters].first[:content], "remarkably curious"
  end

  test "explains when a PDF cannot be parsed" do
    error = assert_raises(Imports::PdfExtractor::Error) do
      Imports::PdfExtractor.new("not a pdf").call
    end
    assert_match(/could not be read/i, error.message)
  end
end
