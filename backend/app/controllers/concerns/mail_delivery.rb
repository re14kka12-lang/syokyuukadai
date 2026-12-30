# メールの送信に失敗しても、処理全体は失敗させない
module MailDelivery
  extend ActiveSupport::Concern

  private

  # 送れたら true
  def deliver_safely
    yield
    true
  rescue StandardError => e
    # 宛先や本文はログに残さない
    Rails.logger.error("メールを送れませんでした: #{e.class}")
    false
  end

  def render_mail_failure
    render json: { message: "メールを送れませんでした。しばらくしてからやり直してください" }, status: :service_unavailable
  end
end
