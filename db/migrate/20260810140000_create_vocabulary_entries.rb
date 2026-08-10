class CreateVocabularyEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :vocabulary_entries do |t|
      t.references :learner, null: false, foreign_key: true
      t.references :word_lookup, null: false, foreign_key: true

      t.timestamps
    end

    add_index :vocabulary_entries, [ :learner_id, :word_lookup_id ], unique: true
  end
end
