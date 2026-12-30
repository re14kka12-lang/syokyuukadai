class User < ApplicationRecord
  include Lockable

  PASSWORD_MIN = 10

  has_secure_password validations: false
  has_secure_password :recovery_code, validations: false

  has_many :sessions, dependent: :delete_all
  has_many :transactions
  has_many :categories
  has_many :accounts
  has_one :balance_setting
  has_one :app_lock

  self.filter_attributes = %i[email password_digest recovery_code_digest]

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email,
    format: { with: URI::MailTo::EMAIL_REGEXP, message: "メールアドレスを正しく入力してください" },
    length: { maximum: 254, message: "メールアドレスが長すぎます" },
    uniqueness: { message: "このメールアドレスは登録できません" }
  validate :password_must_be_strong, if: -> { password_digest_changed? }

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
