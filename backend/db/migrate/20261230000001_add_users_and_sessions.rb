# Webサービス化：利用者とログインの状態を追加し、データを利用者ごとに分ける
# すでにある記録の user_id は空のまま残る。bin/rails users:claim_legacy で引き継ぐ
class AddUsersAndSessions < ActiveRecord::Migration[8.1]
  OWNED = %i[categories transactions balance_settings accounts app_locks].freeze

  def change
    create_table :users do |t|
      t.string :email, limit: 254, null: false
      t.string :password_digest, null: false
      t.string :recovery_code_digest, null: false
      t.integer :failed_attempts, null: false, default: 0
      t.datetime :locked_until
      t.datetime :created_at, null: false
      t.index :email, unique: true
    end

    create_table :sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :token_digest, limit: 64, null: false
      t.datetime :expires_at, null: false
      # 口座画面のロックを解除している間だけ値が入る
      t.string :unlock_digest, limit: 64
      t.datetime :unlock_expires_at
      t.index :token_digest, unique: true
    end

    OWNED.each do |table|
      add_reference table, :user, foreign_key: true, index: false
    end

    add_index :categories, %i[user_id type name], unique: true
    remove_index :categories, column: %i[type name], unique: true
    add_index :accounts, %i[user_id name], unique: true
    remove_index :accounts, column: :name, unique: true
    add_index :transactions, %i[user_id date]
    add_index :balance_settings, :user_id, unique: true
    add_index :app_locks, :user_id, unique: true

    %i[balance_settings app_locks].each do |table|
      remove_index table, column: :singleton, unique: true
      remove_column table, :singleton, :integer, null: false, default: 1
    end
  end
end
