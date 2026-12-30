# 招待したメールアドレス。ここにあるアドレスだけがアカウントを作れる
class CreateInvitations < ActiveRecord::Migration[8.1]
  def change
    create_table :invitations do |t|
      t.string :email, limit: 254, null: false
      t.datetime :created_at, null: false
      t.index :email, unique: true
    end
  end
end
