# 口座のデータは、パスコードで受け取ったトークンがないと読み書きできない
module AccountAuthentication
  extend ActiveSupport::Concern

  included do
    include QuietLogging

    before_action :require_unlock
  end

  private

  def require_unlock
    response.headers["Cache-Control"] = "no-store"
    token = request.authorization.to_s.delete_prefix("Bearer ")
    return if AppLock.first&.valid_token?(token)

    render json: { message: "ロックされています" }, status: :unauthorized
  end
end
