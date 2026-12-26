namespace :account_lock do
  desc "忘れたパスコードを消す(口座のデータは残る。次に開いたときに設定し直す)"
  task reset: :environment do
    AppLock.delete_all
    puts "パスコードを消しました"
  end
end
