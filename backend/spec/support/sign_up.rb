module SignUp
  PASSWORD = "Sakura-2026-pass".freeze

  def sign_up(email = "taro@example.com")
    post "/api/signup", params: { email:, password: PASSWORD }, as: :json
    expect(response).to have_http_status(:created)
    User.find_by!(email:)
  end
end

RSpec.configure { |config| config.include SignUp, type: :request }
