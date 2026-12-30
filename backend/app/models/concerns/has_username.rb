# 利用者と招待で同じ形のユーザーネーム。大文字と小文字、全角と半角は区別しない
module HasUsername
  extend ActiveSupport::Concern

  LENGTH = 3..30
  FORMAT = /\A[\p{L}\p{N}_-]+\z/

  included do
    normalizes :username, with: ->(name) { name.unicode_normalize(:nfkc).strip.downcase }

    validates :username,
      length: { in: LENGTH, message: "ユーザーネームは3〜30文字にしてください" },
      format: { with: FORMAT, message: "ユーザーネームに使えるのは、文字、数字、_、- です" }
  end
end
