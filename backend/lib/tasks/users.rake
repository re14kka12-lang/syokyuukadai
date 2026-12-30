namespace :users do
  desc "登録されているユーザーネームを表示する"
  task list: :environment do
    puts User.order(:username).pluck(:username)
  end

  desc "利用をやめてもらう。アカウントと記録をすべて消す (USER_NAME=...)"
  task remove: :environment do
    user = User.find_by(username: ENV["USER_NAME"].to_s)
    abort "利用者が見つかりません" unless user

    user.withdraw!
    puts "削除しました"
  end

  desc "ログイン機能を追加する前の記録を、指定した利用者に引き継ぐ (USER_NAME=...)"
  task claim_legacy: :environment do
    user = User.find_by(username: ENV["USER_NAME"].to_s)
    abort "利用者が見つかりません。先に画面でアカウントを作ってください" unless user
    abort "この利用者にはすでに記録があるため、引き継げません" if user.transactions.exists? || user.accounts.exists?

    User.transaction do
      # 登録時に用意した初期カテゴリは、前の記録のカテゴリと入れ替える
      if Category.where(user_id: nil).exists?
        Category.where(user:).delete_all
      end
      BalanceSetting.where(user:).delete_all if BalanceSetting.where(user_id: nil).exists?
      AppLock.where(user:).delete_all if AppLock.where(user_id: nil).exists?

      [ Category, Transaction, Account, BalanceSetting, AppLock ].each do |model|
        puts "#{model.table_name}: #{model.where(user_id: nil).update_all(user_id: user.id)}件"
      end
    end
  end
end
