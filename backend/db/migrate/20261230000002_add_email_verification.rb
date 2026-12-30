# メールアドレスの確認と変更に使う列
class AddEmailVerification < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      t.datetime :email_verified_at
      # 変更中の新しいアドレス。確認コードを入力するまで email は変わらない
      t.string :pending_email, limit: 254
      t.string :code_digest, limit: 64
      t.datetime :code_expires_at
      t.datetime :code_sent_at
      t.integer :code_attempts, null: false, default: 0
    end
  end
end
