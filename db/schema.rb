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

ActiveRecord::Schema[8.1].define(version: 2026_11_30_220000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "albums", force: :cascade do |t|
    t.integer "brightness", default: 0, null: false
    t.integer "contrast", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "curated_at"
    t.string "filter", default: "original", null: false
    t.string "layout", default: "two_columns", null: false
    t.bigint "memory_id", null: false
    t.integer "saturation", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["memory_id"], name: "index_albums_on_memory_id", unique: true
  end

  create_table "categories", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "color", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "user_id, lower((name)::text)", name: "index_categories_on_user_id_and_lower_name", unique: true
  end

  create_table "exports", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "status", default: "requested", null: false
    t.integer "memories_total", default: 0, null: false
    t.integer "memories_done", default: 0, null: false
    t.datetime "expires_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_exports_on_user_id"
  end

  create_table "media", force: :cascade do |t|
    t.bigint "album_id", null: false
    t.boolean "cover", default: false, null: false
    t.datetime "created_at", null: false
    t.integer "position", null: false
    t.datetime "updated_at", null: false
    t.index ["album_id"], name: "index_media_on_album_id_cover", unique: true, where: "cover"
    t.unique_constraint ["album_id", "position"], deferrable: :deferred
  end

  create_table "memories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.date "happened_on", null: false
    t.string "location"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.bigint "category_id"
    t.boolean "favorite", default: false, null: false
    t.index ["category_id"], name: "index_memories_on_category_id"
    t.index ["user_id", "happened_on"], name: "index_memories_on_user_id_and_happened_on"
    t.index ["user_id"], name: "index_memories_on_user_id"
  end

  create_table "stickers", force: :cascade do |t|
    t.bigint "album_id"
    t.bigint "media_id"
    t.string "catalog_key", null: false
    t.string "position", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["album_id", "position"], name: "index_stickers_on_album_id_and_position_album_level", unique: true, where: "(media_id IS NULL)"
    t.index ["album_id"], name: "index_stickers_on_album_id"
    t.index ["media_id", "position"], name: "index_stickers_on_media_id_and_position", unique: true, where: "(media_id IS NOT NULL)"
    t.check_constraint "album_id IS NOT NULL OR media_id IS NOT NULL", name: "stickers_have_an_owner"
  end

  create_table "users", force: :cascade do |t|
    t.string "avatar_url"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "google_uid", null: false
    t.string "name"
    t.datetime "updated_at", null: false
    t.datetime "deletion_requested_at"
    t.datetime "tutorial_seen_at"
    t.index ["deletion_requested_at"], name: "index_users_on_deletion_requested_at"
    t.index ["google_uid"], name: "index_users_on_google_uid", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "albums", "memories"
  add_foreign_key "categories", "users"
  add_foreign_key "exports", "users"
  add_foreign_key "media", "albums"
  add_foreign_key "memories", "categories", on_delete: :nullify
  add_foreign_key "memories", "users"
  add_foreign_key "stickers", "albums"
  add_foreign_key "stickers", "media"
end
