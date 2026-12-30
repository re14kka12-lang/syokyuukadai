# メールで送る6桁の確認コード
module EmailVerification
  extend ActiveSupport::Concern

  CODE_LIFETIME = 30.minutes
  RESEND_WAIT = 1.minute
  CODE_ATTEMPTS = 5

  def email_verified?
    email_verified_at.present?
  end

  # 変更中なら新しいアドレス、そうでなければ今のアドレスに送る
  def code_destination
    pending_email.presence || email
  end

  def recently_sent_code?
    code_sent_at.present? && code_sent_at > RESEND_WAIT.ago
  end

  def send_code!
    code = format("%06d", SecureRandom.random_number(1_000_000))
    update_columns(code_digest: digest_code(code), code_expires_at: CODE_LIFETIME.from_now,
      code_sent_at: Time.current, code_attempts: 0)
    UserMailer.code(code_destination, code).deliver_now
  end

  # 正しければ、アドレスを確認済みにする(変更中なら置き換える)
  def confirm_email(input)
    with_lock do
      next false unless usable_code?

      unless ActiveSupport::SecurityUtils.secure_compare(code_digest, digest_code(input.to_s.strip))
        update_columns(code_attempts: code_attempts + 1)
        next false
      end

      first_time = !email_verified?
      # 確認前に招待が取り消されていたら、登録を完了させない
      next false if first_time && !Invitation.exists?(email: code_destination)

      self.email = code_destination
      assign_attributes(pending_email: nil, code_digest: nil, code_expires_at: nil, email_verified_at: Time.current)
      next false unless save

      # 招待は1回だけ使える
      Invitation.where(email:).delete_all if first_time
      true
    end
  end

  private

  def usable_code?
    code_digest.present? && code_expires_at.future? && code_attempts < CODE_ATTEMPTS
  end

  # 送り先も含めて変換するので、別のアドレス宛てのコードは使えない
  def digest_code(code)
    OpenSSL::HMAC.hexdigest("SHA256", Rails.application.secret_key_base, "#{code_destination}:#{code}")
  end
end
