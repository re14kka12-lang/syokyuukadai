require "rails_helper"

RSpec.describe "ログインのAPI", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  def login(password = SignUp::PASSWORD, username = "taro")
    post "/api/login", params: { username:, password: }, as: :json
  end

  it "ログインしていないと、どのデータも読み書きできない" do
    %w[/api/me /api/transactions /api/categories /api/balance /api/accounts /api/lock /api/summary].each do |path|
      get path
      expect(response).to have_http_status(:unauthorized), path
    end

    put "/api/balance", params: { balance: "1" }, as: :json
    expect(response).to have_http_status(:unauthorized)
  end

  it "登録すると初期カテゴリを用意し、Cookie はスクリプトから読めない" do
    user = sign_up

    expect(user.categories.count).to eq(11)
    expect(user.password_digest).not_to include(SignUp::PASSWORD)
    expect(response.parsed_body["recoveryCode"]).to match(/\A(\h{4}-){5}\h{4}\z/)
    expect(response.headers["Set-Cookie"].to_s).to match(/httponly/i).and match(/samesite=strict/i)
  end

  it "弱いパスワードと、使われているユーザーネームは断る" do
    [ "short1a", "abcdefghijk", "1234567890", "password123", "taro-taro-2026" ].each do |password|
      post "/api/signup", params: { username: "taro", password: }, as: :json
      expect(response).to have_http_status(:bad_request), password
    end
    expect(User.count).to eq(0)

    sign_up
    post "/api/signup", params: { username: " ＴＡＲＯ ", password: SignUp::PASSWORD }, as: :json
    expect(response.parsed_body["errors"]["username"]).to include("使えません")
  end

  it "ユーザーネームは日本語も使え、記号や短すぎる名前は使えない" do
    sign_up("はなこー")

    [ "ab", "a b c", "taro@example.com", "a" * 31 ].each do |name|
      user = User.new(username: name, password: SignUp::PASSWORD)
      expect(user).not_to be_valid, name
      expect(user.errors).to have_key(:username), name
    end
  end

  it "ログアウトすると使えなくなる" do
    sign_up
    post "/api/logout", as: :json

    get "/api/me"
    expect(response).to have_http_status(:unauthorized)

    login
    get "/api/me"
    expect(response.parsed_body).to eq("username" => "taro")
  end

  it "ログインは期限が切れると使えなくなる" do
    sign_up

    travel 15.days do
      get "/api/me"
      expect(response).to have_http_status(:unauthorized)
    end
  end

  it "5回間違えると5分間はログインできない" do
    sign_up

    5.times { login("wrong-password-1") }
    expect(response).to have_http_status(:too_many_requests)
    login
    expect(response).to have_http_status(:too_many_requests)

    travel 6.minutes do
      login
      expect(response).to have_http_status(:ok)
    end
  end

  it "パスワードの変更には今のパスワードが必要" do
    sign_up

    put "/api/me/password", params: { currentPassword: "wrong", password: "Momiji-2027-pass" }, as: :json
    expect(response).to have_http_status(:bad_request)

    put "/api/me/password",
      params: { currentPassword: SignUp::PASSWORD, password: "Momiji-2027-pass" }, as: :json
    expect(response).to have_http_status(:no_content)

    login("Momiji-2027-pass")
    expect(response).to have_http_status(:ok)
  end

  it "復旧コードでパスワードを再設定でき、同じコードは2回使えない" do
    sign_up
    code = response.parsed_body["recoveryCode"]
    reset = { username: "taro", recoveryCode: code, password: "Momiji-2027-pass" }

    post "/api/password_reset", params: reset, as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["recoveryCode"]).not_to eq(code)

    post "/api/password_reset", params: reset, as: :json
    expect(response).to have_http_status(:unauthorized)
  end

  it "パスワードが空欄の登録は、理由を返す" do
    post "/api/signup", params: { username: "hanako", password: "" }, as: :json

    expect(response).to have_http_status(:bad_request)
    expect(response.parsed_body["errors"]).to have_key("password")
  end

  it "新しいパスワードが空欄なら、変更を成功にしない" do
    sign_up
    put "/api/me/password", params: { currentPassword: SignUp::PASSWORD, password: "" }, as: :json

    expect(response).to have_http_status(:bad_request)
    expect(response.parsed_body["errors"]).to have_key("password")
  end

  it "再設定で新しいパスワードが空欄なら、復旧コードも変えない" do
    user = sign_up
    code = user.issue_recovery_code
    user.save!

    post "/api/password_reset", params: { username: "taro", recoveryCode: code, password: "" }, as: :json

    expect(response).to have_http_status(:bad_request)
    expect(user.reload.recovery_code_matches?(code)).to be(true)
  end

  it "短い時間にログインを繰り返すと 429 にする" do
    # ユーザーネームを変えて、失敗の回数のロックより先に、回数制限に当たるようにする
    10.times { |i| login("wrong-pass-0", "nobody#{i}") }
    expect(response).to have_http_status(:unauthorized)

    login("wrong-pass-0", "nobody10")
    expect(response).to have_http_status(:too_many_requests)
  end

  def login_from(ip, password = "wrong-password-1", username = "taro")
    post "/api/login", params: { username:, password: }, as: :json, env: { "REMOTE_ADDR" => ip }
  end

  it "他人が間違えてロックされても、別の接続元の本人はログインできる" do
    sign_up
    5.times { login_from("203.0.113.1") }
    expect(response).to have_http_status(:too_many_requests)

    login_from("198.51.100.1", SignUp::PASSWORD)
    expect(response).to have_http_status(:ok)
  end

  it "登録されていないユーザーネームも、同じようにロックする" do
    4.times { login_from("203.0.113.1", "wrong-password-1", "nobody") }
    expect(response).to have_http_status(:unauthorized)

    login_from("203.0.113.1", "wrong-password-1", "nobody")
    expect(response).to have_http_status(:too_many_requests)
  end

  it "接続元を変えても、合計30回間違えるとロックする" do
    sign_up
    6.times { |i| 5.times { login_from("203.0.113.#{i + 1}") } }

    login_from("198.51.100.1", SignUp::PASSWORD)
    expect(response).to have_http_status(:too_many_requests)
  end

  it "ほかのサイトからの書き込みは断る" do
    sign_up

    %w[cross-site same-site].each do |site|
      post "/api/logout", as: :json, headers: { "Sec-Fetch-Site" => site }
      expect(response).to have_http_status(:forbidden), site
    end

    post "/api/logout", as: :json, headers: { "Sec-Fetch-Site" => "same-origin" }
    expect(response).to have_http_status(:no_content)
  end
end
