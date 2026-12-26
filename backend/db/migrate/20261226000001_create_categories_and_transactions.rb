class CreateCategoriesAndTransactions < ActiveRecord::Migration[8.1]
  # 濁点の有無などを区別し、英字の大文字と小文字は区別しない
  COLLATION = "utf8mb4_0900_as_ci"

  def change
    create_table :categories do |t|
      t.string :name, limit: 20, null: false, collation: COLLATION
      t.string :type, limit: 7, null: false
      t.index %i[type name], unique: true
      t.check_constraint "CHAR_LENGTH(name) >= 1", name: "categories_name_present"
      t.check_constraint "type IN ('income', 'expense')", name: "categories_type_valid"
    end

    create_table :transactions do |t|
      t.date :date, null: false
      t.string :type, limit: 7, null: false
      t.integer :amount, null: false
      t.references :category, null: false, foreign_key: true
      t.string :memo, limit: 100, null: false, default: "", collation: COLLATION
      t.datetime :created_at, null: false
      t.index :date
      t.check_constraint "type IN ('income', 'expense')", name: "transactions_type_valid"
      t.check_constraint "amount BETWEEN 1 AND 999999999", name: "transactions_amount_range"
    end
  end
end
