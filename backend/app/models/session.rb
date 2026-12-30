# ログインの状態。端末に渡したトークンは、変換した値だけを保存する
class Session < ApplicationRecord
  LIFETIME = 14.days
  UNLOCK_LIFETIME = 30.minutes

  belongs_to :user

  self.filter_attributes = %i[token_digest unlock_digest]

  def self.digest(token)
    Digest::SHA256.hexdigest(token.to_s)
  end

  def self.start(user)
    where(expires_at: ..Time.current).delete_all
    token = SecureRandom.urlsafe_base64(32)
    create!(user:, token_digest: digest(token), expires_at: LIFETIME.from_now)
    token
  end

  def self.find_by_token(token)
    return if token.blank?

    where(expires_at: Time.current..).find_by(token_digest: digest(token))
  end

  # 口座画面のロックを解除し、口座のAPIに使うトークンを返す
  def unlock!
    token = SecureRandom.urlsafe_base64(32)
    update!(unlock_digest: self.class.digest(token), unlock_expires_at: UNLOCK_LIFETIME.from_now)
    token
  end

  def lock!
    update!(unlock_digest: nil, unlock_expires_at: nil)
  end

  def unlocked_by?(token)
    unlock_digest.present? && unlock_expires_at.future? &&
      ActiveSupport::SecurityUtils.secure_compare(unlock_digest, self.class.digest(token))
  end
end
