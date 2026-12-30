class User < ApplicationRecord
  include Lockable

  PASSWORD_MIN = 10
  USERNAME_LENGTH = 3..30
  USERNAME_FORMAT = /\A[\p{L}\p{N}_-]+\z/

  has_secure_password validations: false
  has_secure_password :recovery_code, validations: false

  has_many :sessions, dependent: :delete_all
  has_many :transactions
  has_many :categories
  has_many :accounts
  has_one :balance_setting
  has_one :app_lock

  self.filter_attributes = %i[username password_digest recovery_code_digest]

  # 大文字と小文字、全角と半角は区別しない
  normalizes :username, with: ->(name) { name.unicode_normalize(:nfkc).strip.downcase }

  validates :username,
    length: { in: USERNAME_LENGTH, message: "ユーザーネームは3〜30文字にしてください" },
    format: { with: USERNAME_FORMAT, message: "ユーザーネームに使えるのは、文字、数字、_、- です" },
    uniqueness: { message: "このユーザーネームは使えません" }
  validate :password_must_be_strong, if: -> { new_record? || password_digest_changed? }

  # 利用者と記録をすべて消す。参照している側から順に消す
  def withdraw!
    with_lock do
      Transaction.where(user_id: id).delete_all
      AccountEntry.where(account_id: Account.where(user_id: id).select(:id)).delete_all
      [ Account, Category, BalanceSetting, AppLock, Session ].each { |model| model.where(user_id: id).delete_all }
      delete
    end
  end

  # 復旧コードは一度だけ画面に出し、保存するのは変換した値だけ
  def issue_recovery_code
    code = SecureRandom.hex(12)
    self.recovery_code = code
    code.scan(/.{4}/).join("-")
  end

  def verify_password(input)
    attempt { authenticate_password(input.to_s).present? }
  end

  # 失敗の回数は LoginThrottle で数える
  def recovery_code_matches?(input)
    authenticate_recovery_code(input.to_s.downcase.gsub(/[^0-9a-f]/, "")).present?
  end

  private

  def password_must_be_strong
    problem = SecretStrength.problem(password, label: "パスワード", min: PASSWORD_MIN, username:)
    errors.add(:password, problem) if problem
  end
end
