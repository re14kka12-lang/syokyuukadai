module SignUp
  PASSWORD = "Sakura-2026-pass".freeze

  # 既定では、メールアドレスを確認済みにする
  def sign_up(email = "taro@example.com", verified: true)
    Invitation.find_or_create_by!(email:)
    post "/api/signup", params: { email:, password: PASSWORD }, as: :json
    expect(response).to have_http_status(:created)
    User.find_by!(email:).tap { _1.update_columns(email_verified_at: Time.current) if verified }
  end
end

RSpec.configure { |config| config.include SignUp, type: :request }
