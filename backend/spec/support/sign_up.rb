module SignUp
  PASSWORD = "Sakura-2026-pass".freeze

  def sign_up(username = "taro")
    post "/api/signup", params: { username:, password: PASSWORD }, as: :json
    expect(response).to have_http_status(:created)
    User.find_by!(username:)
  end
end

RSpec.configure { |config| config.include SignUp, type: :request }
