class User < ApplicationRecord
  include Lockable
  include EmailVerification

  PASSWORD_MIN = 10

  has_secure_password validations: false
  has_secure_password :recovery_code, validations: false

  has_many :sessions, dependent: :delete_all
  has_many :transactions
  has_many :categories
  has_many :accounts
  has_one :balance_setting
  has_one :app_lock

  self.filter_attributes = %i[email pending_email password_digest recovery_code_digest code_digest]

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email,
    format: { with: URI::MailTo::EMAIL_REGEXP, message: "メールアドレスを正しく入力してください" },
    length: { maximum: 254, message: "メールアドレスが長すぎます" },
    uniqueness: { message: "このメールアドレスは登録できません" }
  validate :password_must_be_strong, if: -> { password_digest_changed? }

  # 確認されないまま1日たち、記録もないアカウントは、同じアドレスの登録を妨げないように消す
  def self.discard_unverified(email)
    user = find_by(email:, email_verified_at: nil, created_at: ..1.day.ago)
    return unless user

    user.withdraw! unless [ user.transactions, user.accounts ].any?(&:exists?) || user.balance_setting || user.app_lock
  end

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
    problem = SecretStrength.problem(password, label: "パスワード", min: PASSWORD_MIN, email:)
    errors.add(:password, problem) if problem
  end
end
