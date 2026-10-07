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

ActiveRecord::Schema[8.1].define(version: 2026_09_29_183805) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "albums", force: :cascade do |t|
    t.integer "brightness", default: 0, null: false
    t.integer "contrast", default: 0, null: false
    t.datetime "created_at", null: false
    t.string "filter", default: "original", null: false
    t.string "layout", default: "two_columns", null: false
    t.bigint "memory_id", null: false
    t.integer "saturation", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["memory_id"], name: "index_albums_on_memory_id", unique: true
  end

  create_table "memories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "description"
    t.date "happened_on", null: false
    t.string "location"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id", "happened_on"], name: "index_memories_on_user_id_and_happened_on"
    t.index ["user_id"], name: "index_memories_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "avatar_url"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "google_uid", null: false
    t.string "name"
    t.datetime "updated_at", null: false
    t.index ["google_uid"], name: "index_users_on_google_uid", unique: true
  end

  add_foreign_key "albums", "memories"
  add_foreign_key "memories", "users"
end
