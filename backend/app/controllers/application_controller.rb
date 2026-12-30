class ApplicationController < ActionController::API
  include ActionController::Cookies
  include QuietLogging

  SESSION_COOKIE = :kakeibo_session

  before_action { response.headers["Cache-Control"] = "no-store" }
  before_action :require_json, if: -> { request.post? || request.put? || request.patch? }
  before_action :require_login
  before_action :require_verified_email

  rescue_from ActiveRecord::RecordNotFound do
    render json: { message: "データが見つかりません" }, status: :not_found
  end

  rescue_from ActionDispatch::Http::Parameters::ParseError do
    render json: { message: "送られた内容を読み取れません" }, status: :bad_request
  end

  private

  def current_session
    @current_session ||= Session.find_by_token(cookies[SESSION_COOKIE])
  end

  def current_user
    current_session&.user
  end

  def require_login
    return if current_session

    render json: { code: "login_required", message: "ログインしてください" }, status: :unauthorized
  end

  # メールアドレスを確認するまで、記録は使えない
  def require_verified_email
    return if current_user.nil? || current_user.email_verified?

    render json: { code: "email_unverified", message: "メールアドレスを確認してください" }, status: :forbidden
  end

  def start_session(user)
    cookies[SESSION_COOKIE] = {
      value: Session.start(user), expires: Session::LIFETIME.from_now, path: "/",
      httponly: true, same_site: :strict, secure: Rails.env.production?
    }
  end

  def end_session
    current_session&.destroy
    cookies.delete(SESSION_COOKIE, path: "/")
  end

  # ほかのサイトのフォームから書き込まれないように、JSON だけを受け付ける
  def require_json
    return if request.media_type == "application/json"

    render json: { message: "JSON で送ってください" }, status: :unsupported_media_type
  end

  # errors のキーは、画面の項目名(categoryId など)にそろえる
  def render_errors(record)
    errors = record.errors.group_by_attribute.to_h do |attribute, list|
      [ attribute.to_s.camelize(:lower), list.first.message ]
    end
    render json: { errors: }, status: :bad_request
  end

  def render_field_error(field, message)
    render json: { errors: { field => message } }, status: :bad_request
  end

  # 重要な操作の前に、ログインのパスワードをもう一度確認する。違えば応答を返して false
  def confirm_password(input)
    return true if current_user.verify_password(input)

    message = current_user.locked_out? ? "失敗が続いたため、5分後にやり直してください" : "パスワードが違います"
    render_field_error(:currentPassword, message)
    false
  end

  def too_many_requests
    render json: { message: "操作が多すぎます。しばらくしてからやり直してください" }, status: :too_many_requests
  end
end
