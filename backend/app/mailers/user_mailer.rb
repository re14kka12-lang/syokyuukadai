class UserMailer < ActionMailer::Base
  default from: -> { ENV.fetch("MAIL_FROM", "no-reply@kakeibo.localhost") }

  def code(to, code)
    mail to:, subject: "【家計簿アプリ】確認コード", body: <<~TEXT
      確認コード：#{code}

      このコードは30分間有効です。画面に入力してください。
      心当たりがない場合は、このメールを無視してください。
    TEXT
  end

  def email_changed(old_address)
    mail to: old_address, subject: "【家計簿アプリ】メールアドレスが変更されました", body: <<~TEXT
      アカウントのメールアドレスが変更されました。
      心当たりがない場合は、管理者に連絡してください。
    TEXT
  end

  def withdrawn(to)
    mail to:, subject: "【家計簿アプリ】退会の手続きが完了しました", body: <<~TEXT
      アカウントと記録を削除しました。
      バックアップに残った分は、保存期間(初期設定では14日)が過ぎると消えます。
    TEXT
  end
end
