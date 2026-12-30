class Api::MeController < ApplicationController
  rate_limit to: 10, within: 3.minutes, except: :show, with: -> { too_many_requests }

  def show
    render json: { username: current_user.username }
  end

  def password
    return unless confirm_password(params[:currentPassword])

    user = current_user
    # has_secure_password は空文字を無視するため、空欄は nil にして検証させる
    user.password = params[:password].presence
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

    current_user.withdraw!
    cookies.delete(SESSION_COOKIE, path: "/")
    head :no_content
  end
end
