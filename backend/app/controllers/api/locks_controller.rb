class Api::LocksController < ApplicationController
  include QuietLogging

  before_action { response.headers["Cache-Control"] = "no-store" }

  def show
    render json: { configured: AppLock.exists? }
  end

  # 最初の1回だけ、パスコードを設定できる
  def create
    return render json: { message: "すでに設定されています" }, status: :conflict if AppLock.exists?

    lock = AppLock.new(passcode: params[:passcode].to_s)
    return render_errors(lock) unless lock.save

    render json: { token: lock.token }, status: :created
  end

  def unlock
    lock = AppLock.first
    return render json: { message: "パスコードが設定されていません" }, status: :not_found unless lock

    if lock.unlock(params[:passcode])
      render json: { token: lock.token }
    elsif lock.locked_out?
      render json: { message: "失敗が続いたため、5分後にやり直してください" }, status: :too_many_requests
    else
      render json: { message: "パスコードが違います" }, status: :unauthorized
    end
  end
end
