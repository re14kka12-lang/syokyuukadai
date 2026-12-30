class Api::LocksController < ApplicationController
  rate_limit to: 20, within: 3.minutes, except: %i[show relock], with: -> { too_many_requests }

  def show
    render json: { configured: current_user.app_lock.present? }
  end

  # 最初の1回だけ、パスコードを設定できる
  def create
    return render json: { message: "すでに設定されています" }, status: :conflict if current_user.app_lock

    lock = AppLock.new(user: current_user, passcode: params[:passcode].to_s)
    return render_errors(lock) unless lock.save

    render json: { token: current_session.unlock! }, status: :created
  end

  # 今のパスコードを確認して、新しいものに変える
  def update
    lock = find_lock or return
    return render_passcode_error(lock) unless lock.verify_passcode(params[:currentPasscode])

    replace_passcode(lock)
  end

  # 忘れたときは、ログインのパスワードを確認して設定し直す(口座のデータは残る)
  def reset
    lock = find_lock or return
    return unless confirm_password(params[:currentPassword])

    replace_passcode(lock)
  end

  def unlock
    lock = find_lock or return

    if lock.verify_passcode(params[:passcode])
      render json: { token: current_session.unlock! }
    elsif lock.locked_out?
      render json: { message: "失敗が続いたため、5分後にやり直してください" }, status: :too_many_requests
    else
      render json: { message: "パスコードが違います" }, status: :unauthorized
    end
  end

  # ロックしたら、発行したトークンをすぐに使えなくする
  def relock
    current_session.lock!
    head :no_content
  end

  private

  def find_lock
    current_user.app_lock || (render json: { message: "パスコードが設定されていません" }, status: :not_found) && nil
  end

  def replace_passcode(lock)
    lock.passcode = params[:passcode].presence
    return render_errors(lock) unless lock.save

    lock.update_columns(failed_attempts: 0, locked_until: nil)
    Session.where(user: current_user).update_all(unlock_digest: nil, unlock_expires_at: nil)
    head :no_content
  end

  def render_passcode_error(lock)
    message = lock.locked_out? ? "失敗が続いたため、5分後にやり直してください" : "今のパスコードが違います"
    render_field_error(:currentPasscode, message)
  end
end
