class Api::MeController < ApplicationController
  include MailDelivery

  # アドレスを打ち間違えても直せるように、また退会できるように、確認前でも使える
  skip_before_action :require_verified_email, only: %i[show email withdraw]
  rate_limit to: 10, within: 3.minutes, except: :show, with: -> { too_many_requests }

  def show
    render json: {
      email: current_user.email, verified: current_user.email_verified?,
      pendingEmail: current_user.pending_email
    }
  end

  # 新しいアドレスに確認コードを送る。入力されるまで、アドレスは変わらない
  def email
    return unless confirm_password(params[:currentPassword])

    user = current_user
    address = params[:email].to_s.strip.downcase
    problem = email_problem(address)
    return render_field_error(:email, problem) if problem
    return too_many_requests if user.recently_sent_code?

    user.update_columns(pending_email: address)
    return render_mail_failure unless deliver_safely { user.send_code! }

    head :no_content
  end

  def password
    return unless confirm_password(params[:currentPassword])

    user = current_user
    user.password = params[:password].to_s
    return render_errors(user) unless user.save

    # ほかの端末はログアウトする
    user.sessions.where.not(id: current_session.id).delete_all
    head :no_content
  end

  def recovery_code
    return unless confirm_password(params[:currentPassword])

    code = current_user.issue_recovery_code
    current_user.save!
    render json: { recoveryCode: code }
  end

  # 退会。記録をすべて消すため、パスワードを確認する
  def withdraw
    return unless confirm_password(params[:currentPassword])

    user = current_user
    address = user.email
    user.withdraw!
    cookies.delete(SESSION_COOKIE, path: "/")
    deliver_safely { UserMailer.withdrawn(address).deliver_now }
    head :no_content
  end

  private

  def email_problem(address)
    return "メールアドレスを正しく入力してください" unless address.match?(URI::MailTo::EMAIL_REGEXP) && address.length <= 254
    return "今と同じメールアドレスです" if address == current_user.email

    # 確認前は登録の途中なので、招待していないアドレスには変えられない
    unless current_user.email_verified? || Invitation.exists?(email: address)
      return "このメールアドレスは招待されていません。管理者に招待を依頼してください"
    end

    "このメールアドレスは登録できません" if User.exists?(email: address)
  end
end
