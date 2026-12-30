class Api::AuthController < ApplicationController
  skip_before_action :require_login, except: :logout
  rate_limit to: 10, within: 3.minutes, except: :logout, with: -> { too_many_requests }

  def signup
    user = User.new(username: params[:username].to_s, password: params[:password].to_s)
    code = user.issue_recovery_code
    saved = User.transaction do
      next false unless user.save

      Category.create_defaults!(user)
      true
    end
    return render_errors(user) unless saved

    start_session(user)
    render json: { username: user.username, recoveryCode: code }, status: :created
  end

  def login
    return locked if throttle.locked?

    user = find_user
    # 登録の有無が応答時間の差で分からないように、いなくても同じ計算をする
    BCrypt::Password.create(params[:password].to_s) unless user
    return reject("ユーザーネームかパスワードが違います") unless user&.authenticate_password(params[:password].to_s)

    throttle.succeeded
    start_session(user)
    render json: { username: user.username }
  end

  def logout
    end_session
    head :no_content
  end

  # パスワードを忘れたときは、登録時の復旧コードで設定し直す
  def reset_password
    return locked if throttle.locked?

    user = find_user
    BCrypt::Password.create(params[:recoveryCode].to_s) unless user
    return reject("ユーザーネームか復旧コードが違います") unless user&.recovery_code_matches?(params[:recoveryCode])

    throttle.succeeded

    user.password = params[:password].presence
    code = user.issue_recovery_code
    return render_errors(user) unless user.save

    user.sessions.delete_all
    start_session(user)
    render json: { username: user.username, recoveryCode: code }
  end

  private

  def find_user
    User.find_by(username: params[:username].to_s)
  end

  def throttle
    @throttle ||= LoginThrottle.new(params[:username], request.remote_ip)
  end

  def reject(message)
    throttle.failed
    return locked if throttle.locked?

    render json: { message: }, status: :unauthorized
  end

  def locked
    render json: { message: "失敗が続いたため、5分後にやり直してください" }, status: :too_many_requests
  end
end
