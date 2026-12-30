class Api::AuthController < ApplicationController
  skip_before_action :require_login, except: :logout
  rate_limit to: 10, within: 3.minutes, except: :logout, with: -> { too_many_requests }

  def signup
    # 招待の有無を先に見るので、招待していない名前は使われているかどうかも分からない
    unless Invitation.exists?(username: params[:username].to_s)
      return render_field_error(:username, "このユーザーネームは招待されていません。管理者に招待を依頼してください")
    end

    user = User.new(username: params[:username].to_s, password: params[:password].to_s)
    code = user.issue_recovery_code
    saved = User.transaction do
      next false unless user.save

      # 招待は1回だけ使える
      Invitation.where(username: user.username).delete_all
      Category.create_defaults!(user)
      true
    end
    return render_errors(user) unless saved

    start_session(user)
    render json: { username: user.username, recoveryCode: code }, status: :created
  end

  def login
    user = find_user
    if user&.verify_password(params[:password])
      start_session(user)
      render json: { username: user.username }
    else
      # 登録の有無が応答時間の差で分からないように、いなくても同じ計算をする
      BCrypt::Password.create(params[:password].to_s) unless user
      reject(user, "ユーザーネームかパスワードが違います")
    end
  end

  def logout
    end_session
    head :no_content
  end

  # パスワードを忘れたときは、登録時の復旧コードで設定し直す
  def reset_password
    user = find_user
    unless user&.verify_recovery_code(params[:recoveryCode])
      return reject(user, "ユーザーネームか復旧コードが違います")
    end

    user.password = params[:password].to_s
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

  def reject(user, message)
    return too_many_requests if user&.locked_out?

    render json: { message: }, status: :unauthorized
  end
end
