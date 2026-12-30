# 確認コードの入力と再送。確認が済んでいない利用者も使う
class Api::EmailsController < ApplicationController
  include MailDelivery

  skip_before_action :require_verified_email
  rate_limit to: 10, within: 3.minutes, with: -> { too_many_requests }

  def verify
    user = current_user
    old = user.email
    unless user.confirm_email(params[:code])
      return render_field_error(:code, "確認コードが違うか、期限が切れています")
    end

    deliver_safely { UserMailer.email_changed(old).deliver_now } if old != user.email
    head :no_content
  end

  def resend
    user = current_user
    return head :no_content if user.email_verified? && user.pending_email.blank?
    return too_many_requests if user.recently_sent_code?
    return render_mail_failure unless deliver_safely { user.send_code! }

    head :no_content
  end
end
