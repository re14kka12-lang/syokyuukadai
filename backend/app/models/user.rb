class User < ApplicationRecord
  include Lockable
  include HasUsername

  PASSWORD_MIN = 10

  has_secure_password validations: false
  has_secure_password :recovery_code, validations: false

  has_many :sessions, dependent: :delete_all
  has_many :transactions
  has_many :categories
  has_many :accounts
  has_one :balance_setting
  has_one :app_lock

  self.filter_attributes = %i[username password_digest recovery_code_digest]

  validates :username, uniqueness: { message: "このユーザーネームは使えません" }
  validate :password_must_be_strong, if: -> { password_digest_changed? }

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

  def verify_recovery_code(input)
    attempt { authenticate_recovery_code(input.to_s.downcase.gsub(/[^0-9a-f]/, "")).present? }
  end

  private

  def password_must_be_strong
    problem = SecretStrength.problem(password, label: "パスワード", min: PASSWORD_MIN, username:)
    errors.add(:password, problem) if problem
  end
end
