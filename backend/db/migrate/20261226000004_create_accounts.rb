class CreateAccounts < ActiveRecord::Migration[8.1]
  COLLATION = "utf8mb4_0900_as_ci"

  def change
    create_table :app_locks do |t|
      t.string :passcode_digest, null: false
      t.integer :failed_attempts, null: false, default: 0
      t.datetime :locked_until
      # 2件目を作れないようにする(値は常に1)
      t.integer :singleton, null: false, default: 1
      t.index :singleton, unique: true
    end

    create_table :accounts do |t|
      t.string :name, limit: 30, null: false, collation: COLLATION
      t.integer :opening_balance, null: false, default: 0
      t.datetime :created_at, null: false
      t.index :name, unique: true
    end

    create_table :account_entries do |t|
      t.references :account, null: false, foreign_key: true
      t.date :date, null: false
      t.string :direction, limit: 3, null: false
      t.integer :amount, null: false
      t.string :memo, limit: 100, null: false, default: "", collation: COLLATION
      t.datetime :created_at, null: false
      t.check_constraint "direction IN ('in', 'out')", name: "account_entries_direction_valid"
      t.check_constraint "amount BETWEEN 1 AND 999999999", name: "account_entries_amount_range"
    end
  end
end
