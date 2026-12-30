require "rails_helper"

RSpec.describe "メールアドレスの確認と変更", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  before { ActionMailer::Base.deliveries.clear }

  def last_code
    ActionMailer::Base.deliveries.last.body.to_s[/\d{6}/]
  end

  def verify(code)
    post "/api/email/verify", params: { code: }, as: :json
  end

  it "登録すると確認コードが届き、入力するまで記録は使えない" do
    sign_up(verified: false)
    expect(ActionMailer::Base.deliveries.last.to).to eq([ "taro@example.com" ])

    get "/api/transactions", params: { period: "all" }
    expect(response).to have_http_status(:forbidden)
    expect(response.parsed_body["code"]).to eq("email_unverified")

    verify(last_code)
    expect(response).to have_http_status(:no_content)
    get "/api/transactions", params: { period: "all" }
    expect(response).to have_http_status(:ok)
  end

  it "招待は確認が済むと使えなくなり、退会後は招待し直すまで登録できない" do
    sign_up(verified: false)
    verify(last_code)
    expect(Invitation.count).to eq(0)

    post "/api/me/withdraw", params: { currentPassword: SignUp::PASSWORD }, as: :json
    post "/api/signup", params: { email: "taro@example.com", password: SignUp::PASSWORD }, as: :json
    expect(response).to have_http_status(:bad_request)
  end

  it "確認前は、招待していないアドレスに変更して登録できない" do
    sign_up(verified: false)

    post "/api/me/email",
      params: { currentPassword: SignUp::PASSWORD, email: "other@example.com" }, as: :json

    expect(response).to have_http_status(:bad_request)
    expect(response.parsed_body["errors"]["email"]).to include("招待されていません")
  end

  it "確認前に招待を取り消すと、確認できない" do
    user = sign_up(verified: false)
    Invitation.delete_all

    verify(last_code)

    expect(response).to have_http_status(:bad_request)
    expect(user.reload).not_to be_email_verified
  end

  it "5回間違えたコードは使えなくなる" do
    sign_up(verified: false)
    code = last_code
    wrong = code == "000000" ? "111111" : "000000"

    5.times { verify(wrong) }
    verify(code)

    expect(response).to have_http_status(:bad_request)
  end

  it "期限が切れたコードは使えず、送り直せる" do
    sign_up(verified: false)
    code = last_code

    travel 31.minutes do
      verify(code)
      expect(response).to have_http_status(:bad_request)
      post "/api/email/resend", as: :json
      expect(response).to have_http_status(:no_content)
      verify(last_code)
      expect(response).to have_http_status(:no_content)
    end
  end

  it "新しいアドレスは、コードを入力してから置き換わり、前のアドレスに知らせる" do
    user = sign_up

    travel 2.minutes do
      post "/api/me/email", params: { currentPassword: "wrong", email: "new@example.com" }, as: :json
      expect(response).to have_http_status(:bad_request)

      post "/api/me/email",
        params: { currentPassword: SignUp::PASSWORD, email: "new@example.com" }, as: :json
      expect(response).to have_http_status(:no_content)
      expect(user.reload.email).to eq("taro@example.com")
      expect(ActionMailer::Base.deliveries.last.to).to eq([ "new@example.com" ])

      verify(last_code)
    end

    expect(user.reload.email).to eq("new@example.com")
    expect(ActionMailer::Base.deliveries.last.to).to eq([ "taro@example.com" ])
  end

  it "確認されないまま1日たったアドレスは、登録し直せる" do
    sign_up(verified: false)

    travel 2.days do
      sign_up(verified: false)
    end

    expect(User.count).to eq(1)
  end
end
