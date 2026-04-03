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

ActiveRecord::Schema[8.1].define(version: 2026_04_02_221500) do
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

  create_table "expense_categories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "icon", null: false
    t.integer "ledger_id"
    t.string "name", null: false
    t.string "scope_kind", default: "custom", null: false
    t.string "status", default: "active", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.index ["ledger_id", "scope_kind", "name"], name: "index_expense_categories_on_ledger_scope_name"
    t.index ["ledger_id"], name: "index_expense_categories_on_ledger_id"
    t.index ["scope_kind", "name"], name: "index_expense_categories_on_scope_kind_and_name"
    t.index ["user_id", "name"], name: "index_expense_categories_on_user_id_and_name", unique: true
    t.index ["user_id"], name: "index_expense_categories_on_user_id"
  end

  create_table "expense_collections", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "end_date"
    t.integer "expense_category_id"
    t.integer "ledger_id", null: false
    t.string "name", null: false
    t.date "start_date"
    t.string "status", default: "active", null: false
    t.decimal "total", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["end_date"], name: "index_expense_collections_on_end_date"
    t.index ["expense_category_id"], name: "index_expense_collections_on_expense_category_id"
    t.index ["ledger_id"], name: "index_expense_collections_on_ledger_id"
    t.index ["start_date"], name: "index_expense_collections_on_start_date"
    t.index ["user_id"], name: "index_expense_collections_on_user_id"
  end

  create_table "expense_items", force: :cascade do |t|
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.integer "expense_category_id", null: false
    t.integer "expense_collection_id"
    t.date "expense_date", null: false
    t.integer "ledger_id", null: false
    t.json "metadata", default: {}, null: false
    t.string "name", null: false
    t.text "notes"
    t.string "status", default: "active", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["expense_category_id"], name: "index_expense_items_on_expense_category_id"
    t.index ["expense_collection_id"], name: "index_expense_items_on_expense_collection_id"
    t.index ["expense_date"], name: "index_expense_items_on_expense_date"
    t.index ["ledger_id"], name: "index_expense_items_on_ledger_id"
    t.index ["user_id"], name: "index_expense_items_on_user_id"
  end

  create_table "ledger_memberships", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.boolean "is_default", default: false, null: false
    t.integer "ledger_id", null: false
    t.string "role", default: "member", null: false
    t.string "status", default: "active", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["ledger_id", "user_id"], name: "index_ledger_memberships_on_ledger_id_and_user_id", unique: true
    t.index ["ledger_id"], name: "index_ledger_memberships_on_ledger_id"
    t.index ["user_id", "is_default"], name: "index_ledger_memberships_on_user_id_and_is_default"
    t.index ["user_id"], name: "index_ledger_memberships_on_user_id"
  end

  create_table "ledgers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.integer "owner_user_id", null: false
    t.string "status", default: "active", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_user_id", "name"], name: "index_ledgers_on_owner_user_id_and_name_active", unique: true, where: "status = 'active'"
    t.index ["owner_user_id"], name: "index_ledgers_on_owner_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "avatar_url"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "identifier"
    t.string "login_type", default: "google", null: false
    t.string "name", null: false
    t.string "status", default: "active", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["identifier"], name: "index_users_on_identifier", unique: true
    t.index ["login_type", "identifier"], name: "index_users_on_login_type_and_identifier", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "expense_categories", "ledgers"
  add_foreign_key "expense_categories", "users"
  add_foreign_key "expense_collections", "expense_categories"
  add_foreign_key "expense_collections", "ledgers"
  add_foreign_key "expense_collections", "users"
  add_foreign_key "expense_items", "expense_categories"
  add_foreign_key "expense_items", "expense_collections"
  add_foreign_key "expense_items", "ledgers"
  add_foreign_key "expense_items", "users"
  add_foreign_key "ledger_memberships", "ledgers"
  add_foreign_key "ledger_memberships", "users"
  add_foreign_key "ledgers", "users", column: "owner_user_id"
end
