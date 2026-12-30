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

ActiveRecord::Schema[8.1].define(version: 2026_12_30_000003) do
  create_table "account_entries", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.date "date", null: false
    t.string "direction", limit: 3, null: false
    t.integer "amount", null: false
    t.string "memo", limit: 100, default: "", null: false, collation: "utf8mb4_0900_as_ci"
    t.datetime "created_at", null: false
    t.index ["account_id"], name: "index_account_entries_on_account_id"
    t.check_constraint "`amount` between 1 and 999999999", name: "account_entries_amount_range"
    t.check_constraint "`direction` in (_utf8mb4'in',_utf8mb4'out')", name: "account_entries_direction_valid"
  end

  create_table "accounts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.string "name", limit: 30, null: false, collation: "utf8mb4_0900_as_ci"
    t.integer "opening_balance", default: 0, null: false
    t.datetime "created_at", null: false
    t.bigint "user_id"
    t.index ["user_id", "name"], name: "index_accounts_on_user_id_and_name", unique: true
  end

  create_table "app_locks", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.string "passcode_digest", null: false
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "locked_until"
    t.bigint "user_id"
    t.index ["user_id"], name: "index_app_locks_on_user_id", unique: true
  end

  create_table "balance_settings", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "opening_balance", null: false
    t.bigint "user_id"
    t.index ["user_id"], name: "index_balance_settings_on_user_id", unique: true
  end

  create_table "categories", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.string "name", limit: 20, null: false, collation: "utf8mb4_0900_as_ci"
    t.string "type", limit: 7, null: false
    t.string "color", limit: 7, default: "#495057", null: false
    t.bigint "user_id"
    t.index ["user_id", "type", "name"], name: "index_categories_on_user_id_and_type_and_name", unique: true
    t.check_constraint "`type` in (_utf8mb4'income',_utf8mb4'expense')", name: "categories_type_valid"
    t.check_constraint "char_length(`name`) >= 1", name: "categories_name_present"
  end

  create_table "invitations", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.string "email", limit: 254, null: false
    t.datetime "created_at", null: false
    t.index ["email"], name: "index_invitations_on_email", unique: true
  end

  create_table "sessions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "token_digest", limit: 64, null: false
    t.datetime "expires_at", null: false
    t.string "unlock_digest", limit: 64
    t.datetime "unlock_expires_at"
    t.index ["token_digest"], name: "index_sessions_on_token_digest", unique: true
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "transactions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.date "date", null: false
    t.string "type", limit: 7, null: false
    t.integer "amount", null: false
    t.bigint "category_id", null: false
    t.string "memo", limit: 100, default: "", null: false, collation: "utf8mb4_0900_as_ci"
    t.datetime "created_at", null: false
    t.bigint "user_id"
    t.index ["category_id"], name: "index_transactions_on_category_id"
    t.index ["date"], name: "index_transactions_on_date"
    t.index ["user_id", "date"], name: "index_transactions_on_user_id_and_date"
    t.check_constraint "`amount` between 1 and 999999999", name: "transactions_amount_range"
    t.check_constraint "`type` in (_utf8mb4'income',_utf8mb4'expense')", name: "transactions_type_valid"
  end

  create_table "users", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.string "email", limit: 254, null: false
    t.string "password_digest", null: false
    t.string "recovery_code_digest", null: false
    t.integer "failed_attempts", default: 0, null: false
    t.datetime "locked_until"
    t.datetime "created_at", null: false
    t.datetime "email_verified_at"
    t.string "pending_email", limit: 254
    t.string "code_digest", limit: 64
    t.datetime "code_expires_at"
    t.datetime "code_sent_at"
    t.integer "code_attempts", default: 0, null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "account_entries", "accounts"
  add_foreign_key "accounts", "users"
  add_foreign_key "app_locks", "users"
  add_foreign_key "balance_settings", "users"
  add_foreign_key "categories", "users"
  add_foreign_key "sessions", "users"
  add_foreign_key "transactions", "categories"
  add_foreign_key "transactions", "users"
end
