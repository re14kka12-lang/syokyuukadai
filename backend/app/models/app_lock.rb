# 口座画面のパスコード。1件だけ持つ
class AppLock < ApplicationRecord
  MAX_ATTEMPTS = 5
  LOCK_TIME = 5.minutes
  TOKEN_LIFETIME = 30.minutes

  has_secure_password :passcode, validations: false

  validates :passcode,
    presence: { message: "パスコードを入力してください" },
    length: { in: 6..64, message: "パスコードは6〜64文字にしてください" }

  def locked_out?
    locked_until.present? && locked_until.future?
  end

  # 失敗が続いたら、しばらく受け付けない
  def unlock(input)
    with_lock do
      next false if locked_out?

      if authenticate_passcode(input.to_s)
        update_columns(failed_attempts: 0, locked_until: nil)
        true
      else
        attempts = failed_attempts + 1
        over = attempts >= MAX_ATTEMPTS
        update_columns(failed_attempts: over ? 0 : attempts, locked_until: over ? LOCK_TIME.from_now : nil)
        false
      end
    end
  end

  def token
    verifier.generate(fingerprint, expires_in: TOKEN_LIFETIME)
  end

  # パスコードを設定し直すと、前のトークンは使えなくなる
  def valid_token?(token)
    verifier.verified(token.to_s) == fingerprint
  end

  private

  def fingerprint
    passcode_digest.last(16)
  end

  def verifier
    Rails.application.message_verifier("account_lock")
  end
end
