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

ActiveRecord::Schema[8.1].define(version: 2026_12_26_000003) do
  create_table "categories", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.string "name", limit: 20, null: false, collation: "utf8mb4_0900_as_ci"
    t.string "type", limit: 7, null: false
    t.string "color", limit: 7, default: "#495057", null: false
    t.index ["type", "name"], name: "index_categories_on_type_and_name", unique: true
    t.check_constraint "`type` in (_utf8mb4'income',_utf8mb4'expense')", name: "categories_type_valid"
    t.check_constraint "char_length(`name`) >= 1", name: "categories_name_present"
  end

  create_table "transactions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.date "date", null: false
    t.string "type", limit: 7, null: false
    t.integer "amount", null: false
    t.bigint "category_id", null: false
    t.string "memo", limit: 100, default: "", null: false, collation: "utf8mb4_0900_as_ci"
    t.datetime "created_at", null: false
    t.index ["category_id"], name: "index_transactions_on_category_id"
    t.index ["date"], name: "index_transactions_on_date"
    t.check_constraint "`amount` between 1 and 999999999", name: "transactions_amount_range"
    t.check_constraint "`type` in (_utf8mb4'income',_utf8mb4'expense')", name: "transactions_type_valid"
  end

  add_foreign_key "transactions", "categories"
end
