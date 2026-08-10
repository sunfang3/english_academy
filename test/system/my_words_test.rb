require "application_system_test_case"

class MyWordsTest < ApplicationSystemTestCase
  setup do
    @book = Book.create!(title: "A Test Story", author: "A Writer", status: "ready")
    @chapter = @book.chapters.create!(
      position: 1,
      title: "The Beginning",
      content: "A striking moment felt remarkable."
    )
    @book.update!(total_words: @chapter.content.split.size)
  end

  test "saves a selected word and removes it from My Words" do
    visit reader_path(@chapter)

    select_text("remarkable", from: find(".reading-line"))

    within(".word-popover") do
      assert_text "remarkable"
      assert_text "非凡的；引人注目的"
      assert_button "Save to My Words"

      click_button "Save to My Words"

      assert_button "✓ Saved to My Words"
      assert_text "Saved. You can find it in My Words."
    end

    click_link "My words"

    assert_selector "h1", text: "My Words"
    assert_selector ".word-entry", count: 1 do |entry|
      assert_text "remarkable"
      assert_text "非凡的；引人注目的"
      assert_text "A striking moment felt remarkable."
      assert_text @book.title
      assert_text @chapter.title
    end

    accept_confirm "Remove remarkable from My Words?" do
      find("button[aria-label='Remove remarkable from My Words']").click
    end

    assert_text "Your word list is ready"
    assert_no_selector ".word-entry"
  end

  private

  def select_text(text, from:)
    page.execute_script(<<~JAVASCRIPT, from.native, text)
      const root = arguments[0]
      const text = arguments[1]
      const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT)
      let node

      while ((node = walker.nextNode())) {
        const start = node.textContent.indexOf(text)
        if (start === -1) continue

        const range = document.createRange()
        range.setStart(node, start)
        range.setEnd(node, start + text.length)

        const selection = window.getSelection()
        selection.removeAllRanges()
        selection.addRange(range)
        root.dispatchEvent(new MouseEvent("mouseup", { bubbles: true }))
        return
      }

      throw new Error(`Could not find ${text} inside the reading line`)
    JAVASCRIPT
  end
end
