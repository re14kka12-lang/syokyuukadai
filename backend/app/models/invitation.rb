# 招待。登録したら消すため、退会した人は招待し直すまで登録できない
class Invitation < ApplicationRecord
  include HasUsername

  self.filter_attributes = %i[username]

  validates :username, uniqueness: { message: "すでに招待しています" }
end
