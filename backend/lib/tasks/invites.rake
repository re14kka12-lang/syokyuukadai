namespace :invites do
  desc "招待する (EMAIL=...)"
  task add: :environment do
    email = ENV["EMAIL"].to_s
    abort "このアドレスはすでに登録されています" if User.where.not(email_verified_at: nil).exists?(email:)

    invitation = Invitation.new(email:)
    abort invitation.errors.map(&:message).join("、") unless invitation.save

    puts "招待しました: #{invitation.email}"
  end

  desc "招待を取り消す (EMAIL=...)"
  task remove: :environment do
    count = Invitation.where(email: ENV["EMAIL"].to_s).delete_all
    puts count.positive? ? "招待を取り消しました" : "招待がありません"
  end

  desc "招待中と登録済みのアドレスを表示する"
  task list: :environment do
    puts "招待中:", Invitation.order(:email).pluck(:email).map { "  #{_1}" }
    puts "登録済み:", User.order(:email).pluck(:email).map { "  #{_1}" }
  end
end
