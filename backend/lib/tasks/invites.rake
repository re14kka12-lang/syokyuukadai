namespace :invites do
  desc "招待する (USER_NAME=...)"
  task add: :environment do
    username = ENV["USER_NAME"].to_s
    abort "このユーザーネームはすでに登録されています" if User.exists?(username:)

    invitation = Invitation.new(username:)
    abort invitation.errors.map(&:message).join("、") unless invitation.save

    puts "招待しました: #{invitation.username}"
  end

  desc "招待を取り消す (USER_NAME=...)"
  task remove: :environment do
    count = Invitation.where(username: ENV["USER_NAME"].to_s).delete_all
    puts count.positive? ? "招待を取り消しました" : "招待がありません"
  end

  desc "招待中と登録済みのユーザーネームを表示する"
  task list: :environment do
    puts "招待中:", Invitation.order(:username).pluck(:username).map { "  #{_1}" }
    puts "登録済み:", User.order(:username).pluck(:username).map { "  #{_1}" }
  end
end
