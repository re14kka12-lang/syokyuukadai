# 招待制をやめる
class DropInvitations < ActiveRecord::Migration[8.1]
  def change
    drop_table :invitations do |t|
      t.string :username, limit: 30, null: false, collation: "utf8mb4_0900_as_ci"
      t.datetime :created_at, null: false
      t.index :username, unique: true
    end
  end
end
