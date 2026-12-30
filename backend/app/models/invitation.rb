# 招待。アドレスの確認が済んだら消すため、退会した人は招待し直すまで登録できない
class Invitation < ApplicationRecord
  self.filter_attributes = %i[email]

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email,
    format: { with: URI::MailTo::EMAIL_REGEXP, message: "メールアドレスを正しく入力してください" },
    length: { maximum: 254, message: "メールアドレスが長すぎます" },
    uniqueness: { message: "すでに招待しています" }
end
