# メールアドレスをやめて、ユーザーネームでログインする
class UseUsername < ActiveRecord::Migration[8.1]
  def up
    # 招待はアドレス宛てなので、作り直してもらう
    execute "DELETE FROM invitations"

    %i[users invitations].each do |table|
      rename_column table, :email, :username
      change_column table, :username, :string, limit: 30, null: false, collation: "utf8mb4_0900_as_ci"
    end

    remove_columns :users, :email_verified_at, :code_expires_at, :code_sent_at, type: :datetime
    remove_columns :users, :pending_email, :code_digest, type: :string
    remove_column :users, :code_attempts, :integer, default: 0, null: false
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
