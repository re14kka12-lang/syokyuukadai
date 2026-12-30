# 口座画面のパスコード。利用者ごとに1件だけ持つ
class AppLock < ApplicationRecord
  include Lockable

  PASSCODE_MIN = 8

  belongs_to :user

  has_secure_password :passcode, validations: false

  validate :passcode_must_be_strong, if: -> { new_record? || passcode_digest_changed? }

  def verify_passcode(input)
    attempt { authenticate_passcode(input.to_s).present? }
  end

  private

  def passcode_must_be_strong
    problem = SecretStrength.problem(passcode, label: "パスコード", min: PASSCODE_MIN, username: user&.username)
    errors.add(:passcode, problem) if problem
  end
end
