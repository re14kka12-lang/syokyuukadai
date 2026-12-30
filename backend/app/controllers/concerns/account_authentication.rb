# 口座のデータは、ログインに加えて、パスコードで受け取ったトークンがないと読み書きできない
module AccountAuthentication
  extend ActiveSupport::Concern

  included do
    before_action :require_unlock
  end

  private

  def require_unlock
    token = request.authorization.to_s.delete_prefix("Bearer ")
    return if current_session.unlocked_by?(token)

    render json: { message: "ロックされています" }, status: :unauthorized
  end
end
