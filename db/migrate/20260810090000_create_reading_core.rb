class CreateReadingCore < ActiveRecord::Migration[8.1]
  def change
    create_table :learners do |t|
      t.string :session_token, null: false
      t.string :display_name, null: false, default: "Reader"
      t.timestamps
    end
    add_index :learners, :session_token, unique: true

    create_table :books do |t|
      t.string :title, null: false
      t.string :author, null: false, default: "Unknown author"
      t.string :source_format, null: false, default: "epub"
      t.string :status, null: false, default: "ready"
      t.string :cover_color, null: false, default: "indigo"
      t.integer :total_words, null: false, default: 0
      t.timestamps
    end

    create_table :chapters do |t|
      t.references :book, null: false, foreign_key: true
      t.integer :position, null: false
      t.string :title, null: false
      t.text :content, null: false
      t.text :companion_data, null: false, default: "{}"
      t.timestamps
    end
    add_index :chapters, %i[book_id position], unique: true

    create_table :reading_progresses do |t|
      t.references :learner, null: false, foreign_key: true
      t.references :book, null: false, foreign_key: true
      t.references :chapter, null: false, foreign_key: true
      t.integer :line_offset, null: false, default: 0
      t.integer :percentage, null: false, default: 0
      t.datetime :last_read_at
      t.timestamps
    end
    add_index :reading_progresses, %i[learner_id book_id], unique: true

    create_table :word_lookups do |t|
      t.references :learner, null: false, foreign_key: true
      t.references :chapter, null: false, foreign_key: true
      t.string :term, null: false
      t.string :normalized_term, null: false
      t.text :sentence, null: false
      t.text :explanation_data, null: false, default: "{}"
      t.string :provider, null: false, default: "deepseek"
      t.timestamps
    end
    add_index :word_lookups, %i[learner_id chapter_id normalized_term]
  end
end
