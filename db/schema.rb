# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_08_10_140000) do
  create_table "_honker_dead", id: :integer, default: nil, force: :cascade do |t|
    t.integer "attempts", default: 0, null: false
    t.integer "created_at", default: -> { "unixepoch()" }, null: false
    t.integer "died_at", default: -> { "unixepoch()" }, null: false
    t.text "last_error"
    t.integer "max_attempts", default: 0, null: false
    t.text "payload", null: false
    t.integer "priority", default: 0, null: false
    t.text "queue", null: false
    t.integer "run_at", default: 0, null: false
  end

  create_table "_honker_live", force: :cascade do |t|
    t.integer "attempts", default: 0, null: false
    t.integer "claim_expires_at"
    t.integer "created_at", default: -> { "unixepoch()" }, null: false
    t.integer "expires_at"
    t.integer "max_attempts", default: 3, null: false
    t.text "payload", null: false
    t.integer "priority", default: 0, null: false
    t.text "queue", null: false
    t.integer "run_at", default: -> { "unixepoch()" }, null: false
    t.text "state", default: "pending", null: false
    t.text "worker_id"
    t.index ["queue", "claim_expires_at"], name: "_honker_live_processing_deadline", where: "state = 'processing'"
    t.index ["queue", "priority", "run_at", "id"], name: "_honker_live_claim", where: "state IN ('pending', 'processing')"
    t.index ["queue", "run_at"], name: "_honker_live_pending_deadline", where: "state = 'pending'"
  end

  create_table "_honker_locks", primary_key: "name", id: :text, force: :cascade do |t|
    t.integer "expires_at", null: false
    t.text "owner", null: false
  end

  create_table "_honker_notifications", force: :cascade do |t|
    t.text "channel", null: false
    t.integer "created_at", default: -> { "unixepoch()" }, null: false
    t.text "payload", null: false
    t.index ["channel", "id"], name: "_honker_notifications_recent"
  end

  create_table "_honker_rate_limits", primary_key: ["name", "window_start"], force: :cascade do |t|
    t.integer "count", default: 0, null: false
    t.text "name", null: false
    t.integer "window_start", null: false
  end

  create_table "_honker_results", primary_key: "job_id", id: :integer, default: nil, force: :cascade do |t|
    t.integer "created_at", default: -> { "unixepoch()" }, null: false
    t.integer "expires_at"
    t.text "value"
  end

  create_table "_honker_scheduler_tasks", primary_key: "name", id: :text, force: :cascade do |t|
    t.text "cron_expr", null: false
    t.integer "enabled", default: 1, null: false
    t.integer "expires_s"
    t.integer "max_attempts", default: 3, null: false
    t.integer "next_fire_at", null: false
    t.text "payload", null: false
    t.integer "priority", default: 0, null: false
    t.text "queue", null: false
  end

  create_table "_honker_stream", primary_key: "offset", force: :cascade do |t|
    t.integer "created_at", default: -> { "unixepoch()" }, null: false
    t.text "key"
    t.text "payload", null: false
    t.text "topic", null: false
    t.index ["topic", "offset"], name: "_honker_stream_topic"
  end

  create_table "_honker_stream_consumers", primary_key: ["name", "topic"], force: :cascade do |t|
    t.text "name", null: false
    t.integer "offset", default: 0, null: false
    t.text "topic", null: false
  end

  create_table "active_storage_attachments", id: :integer, default: nil, force: :cascade do |t|
    t.integer "blob_id", null: false
    t.text "created_at", limit: 6, null: false
    t.text "name", null: false
    t.integer "record_id", null: false
    t.text "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", id: :integer, default: nil, force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.text "checksum"
    t.text "content_type"
    t.text "created_at", limit: 6, null: false
    t.text "filename", null: false
    t.text "key", null: false
    t.text "metadata"
    t.text "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", id: :integer, default: nil, force: :cascade do |t|
    t.integer "blob_id", null: false
    t.text "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "books", id: :integer, default: nil, force: :cascade do |t|
    t.text "author", default: "Unknown author", null: false
    t.text "cover_color", default: "indigo", null: false
    t.text "created_at", limit: 6, null: false
    t.integer "owner_id"
    t.text "processing_error"
    t.text "source_format", default: "epub", null: false
    t.text "status", default: "ready", null: false
    t.text "title", null: false
    t.integer "total_words", default: 0, null: false
    t.text "updated_at", limit: 6, null: false
    t.index ["owner_id"], name: "index_books_on_owner_id"
  end

  create_table "chapters", id: :integer, default: nil, force: :cascade do |t|
    t.integer "book_id", null: false
    t.text "companion_data", default: "{}", null: false
    t.text "content", null: false
    t.text "created_at", limit: 6, null: false
    t.integer "position", null: false
    t.text "title", null: false
    t.text "updated_at", limit: 6, null: false
    t.index ["book_id", "position"], name: "index_chapters_on_book_id_and_position", unique: true
    t.index ["book_id"], name: "index_chapters_on_book_id"
  end

  create_table "learners", id: :integer, default: nil, force: :cascade do |t|
    t.text "created_at", limit: 6, null: false
    t.text "display_name", default: "Reader", null: false
    t.text "session_token", null: false
    t.text "updated_at", limit: 6, null: false
    t.index ["session_token"], name: "index_learners_on_session_token", unique: true
  end

  create_table "reading_progresses", id: :integer, default: nil, force: :cascade do |t|
    t.integer "book_id", null: false
    t.integer "chapter_id", null: false
    t.text "created_at", limit: 6, null: false
    t.text "last_read_at", limit: 6
    t.integer "learner_id", null: false
    t.integer "line_offset", default: 0, null: false
    t.integer "percentage", default: 0, null: false
    t.text "updated_at", limit: 6, null: false
    t.index ["book_id"], name: "index_reading_progresses_on_book_id"
    t.index ["chapter_id"], name: "index_reading_progresses_on_chapter_id"
    t.index ["learner_id", "book_id"], name: "index_reading_progresses_on_learner_id_and_book_id", unique: true
    t.index ["learner_id"], name: "index_reading_progresses_on_learner_id"
  end

  create_table "vocabulary_entries", id: :integer, default: nil, force: :cascade do |t|
    t.text "created_at", limit: 6, null: false
    t.integer "learner_id", null: false
    t.text "updated_at", limit: 6, null: false
    t.integer "word_lookup_id", null: false
    t.index ["learner_id", "word_lookup_id"], name: "index_vocabulary_entries_on_learner_id_and_word_lookup_id", unique: true
    t.index ["learner_id"], name: "index_vocabulary_entries_on_learner_id"
    t.index ["word_lookup_id"], name: "index_vocabulary_entries_on_word_lookup_id"
  end

  create_table "word_lookups", id: :integer, default: nil, force: :cascade do |t|
    t.integer "chapter_id", null: false
    t.text "created_at", limit: 6, null: false
    t.text "explanation_data", default: "{}", null: false
    t.integer "learner_id", null: false
    t.text "normalized_term", null: false
    t.text "provider", default: "deepseek", null: false
    t.text "sentence", null: false
    t.text "term", null: false
    t.text "updated_at", limit: 6, null: false
    t.index ["chapter_id"], name: "index_word_lookups_on_chapter_id"
    t.index ["learner_id", "chapter_id", "normalized_term"], name: "idx_on_learner_id_chapter_id_normalized_term_f2d7a204e6"
    t.index ["learner_id"], name: "index_word_lookups_on_learner_id"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "books", "learners", column: "owner_id"
  add_foreign_key "chapters", "books"
  add_foreign_key "reading_progresses", "books"
  add_foreign_key "reading_progresses", "chapters"
  add_foreign_key "reading_progresses", "learners"
  add_foreign_key "vocabulary_entries", "learners"
  add_foreign_key "vocabulary_entries", "word_lookups"
  add_foreign_key "word_lookups", "chapters"
  add_foreign_key "word_lookups", "learners"
end
