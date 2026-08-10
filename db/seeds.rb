# Public-domain sample content gives a new installation a complete reader flow.
book = Book.find_or_initialize_by(title: "Alice's Adventures in Wonderland")
book.update!(author: "Lewis Carroll", source_format: "epub", status: "ready", cover_color: "indigo")

chapters = [
  {
    position: 1,
    title: "Down the Rabbit-Hole",
    content: <<~TEXT,
      Alice was beginning to get very tired of sitting by her sister on the bank, and of having nothing to do. Once or twice she had peeped into the book her sister was reading, but it had no pictures or conversations in it. “And what is the use of a book,” thought Alice, “without pictures or conversations?”
      So she was considering in her own mind whether the pleasure of making a daisy-chain would be worth the trouble of getting up and picking the daisies. Suddenly a White Rabbit with pink eyes ran close by her. There was nothing so very remarkable in that. Nor did Alice think it so very much out of the way to hear the Rabbit say to itself, “Oh dear! Oh dear! I shall be late!”
      When she thought it over afterwards, it occurred to her that she ought to have wondered at this. But at the time it all seemed quite natural. The Rabbit actually took a watch out of its waistcoat-pocket, looked at it, and then hurried on. Alice started to her feet, for it flashed across her mind that she had never before seen a rabbit with either a waistcoat-pocket or a watch to take out of it.
      Burning with curiosity, she ran across the field after it. Fortunately she was just in time to see it pop down a large rabbit-hole under the hedge. In another moment down went Alice after it, never once considering how in the world she was to get out again. The rabbit-hole went straight on like a tunnel for some way, and then dipped suddenly down. Alice had not a moment to think about stopping herself before she found herself falling down a very deep well.
      Either the well was very deep, or she fell very slowly, for she had plenty of time as she went down to look about her. First, she tried to make out what she was coming to. She looked down, but it was too dark to see anything. Then she looked at the sides of the well and noticed that they were filled with cupboards and bookshelves. Here and there she saw maps and pictures hung upon pegs.
    TEXT
    companion: { words: [
      { term: "considering", meaning: "考虑到；此处引出 Alice 心里的权衡" },
      { term: "remarkable", meaning: "非凡的，值得注意的" },
      { term: "burning with curiosity", meaning: "好奇心强烈得按捺不住" }
    ] }
  },
  {
    position: 2,
    title: "The Pool of Tears",
    content: <<~TEXT,
      “Curiouser and curiouser!” cried Alice. She was so much surprised that for the moment she quite forgot how to speak good English. “Now I’m opening out like the largest telescope that ever was! Good-bye, feet!” For when she looked down at her feet, they seemed to be almost out of sight, they were getting so far off.
      “Oh, my poor little feet, I wonder who will put on your shoes and stockings for you now, dears?” Alice went on planning to herself how she would manage it. She decided that she must be kind to them, or perhaps they would not walk the way she wanted to go. Just then her head struck against the roof of the hall. In fact, she was now more than nine feet high.
      She at once took up the little golden key and hurried off to the garden door. Poor Alice! It was as much as she could do, lying down on one side, to look through into the garden with one eye. To get through was more hopeless than ever. She sat down and began to cry again.
      “You ought to be ashamed of yourself,” said Alice, “a great girl like you, to go on crying in this way!” She generally gave herself very good advice, though she very seldom followed it. Soon there was a large pool all round her, about four inches deep and reaching halfway down the hall. After a time she heard a little pattering of feet in the distance.
      It was the White Rabbit returning, splendidly dressed, with a pair of white kid gloves in one hand and a large fan in the other. He came trotting along in a great hurry, muttering to himself as he came. Alice was ready to ask for help, though she felt very nervous about speaking to him. The Rabbit started violently, dropped the gloves and the fan, and hurried away into the darkness.
    TEXT
    companion: { words: [
      { term: "out of sight", meaning: "看不见；超出视线" },
      { term: "ought to", meaning: "应该，带有建议或责任意味" },
      { term: "muttering", meaning: "低声自言自语" }
    ] }
  },
  {
    position: 3,
    title: "A Caucus-Race and a Long Tale",
    content: <<~TEXT,
      They were indeed a strange-looking party that gathered on the bank. The birds had wet feathers, the animals had fur clinging close to them, and all were uncomfortable. The first question was how to get dry again. They held a discussion, and after a few minutes it seemed quite natural to Alice to find herself talking familiarly with them.
      At last the Mouse called out, “Sit down, all of you, and listen to me! I’ll soon make you dry enough!” They all sat down at once, in a large ring, with the Mouse in the middle. Alice kept her eyes anxiously fixed on it, for she felt sure she would catch a bad cold if she did not get dry very soon.
      The Mouse began a very dry history lesson, but no one seemed to become any drier. After a while the Dodo stood up and declared that the best thing to get them dry would be a Caucus-race. Alice asked what that was, but the Dodo said the best way to explain it was to do it. First it marked out a race-course in a sort of circle.
      There was no clear starting place, and everyone began running when they liked. They stopped when they liked, too, so it was not easy to know when the race was over. At last the Dodo suddenly called out that the race was finished, and they all crowded around it, asking who had won.
      The Dodo sat for a long time with one finger pressed upon its forehead. At last it announced that everybody had won, and all must have prizes. Alice thought this was a very curious way of deciding a race, but she reached into her pocket for a box of sweets. There was exactly one piece for each of them.
    TEXT
    companion: { words: [
      { term: "clinging", meaning: "紧贴；粘附" },
      { term: "familiarly", meaning: "熟络地；不拘束地" },
      { term: "marked out", meaning: "划出，标示出一块区域" }
    ] }
  }
]

chapters.each do |attributes|
  chapter = book.chapters.find_or_initialize_by(position: attributes[:position])
  chapter.update!(title: attributes[:title], content: attributes[:content], companion_data: attributes[:companion].to_json)
end

book.update!(total_words: book.chapters.sum { |chapter| chapter.content.scan(/[[:alpha:]']+/).size })
