require "rails_helper"

RSpec.describe "口座のAPI", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:passcode) { "kuma-4821-mori" }
  let!(:user) { sign_up }

  def setup_lock
    post "/api/lock", params: { passcode: }, as: :json
    { "Authorization" => "Bearer #{response.parsed_body['token']}" }
  end

  it "パスコードがないと読み書きできない" do
    setup_lock
    account = user.accounts.create!(name: "生活費", opening_balance: 1000)

    get "/api/accounts"
    expect(response).to have_http_status(:unauthorized)
    expect(response.body).not_to include("生活費")

    get "/api/accounts", headers: { "Authorization" => "Bearer wrong" }
    expect(response).to have_http_status(:unauthorized)

    delete "/api/accounts/#{account.id}"
    expect(response).to have_http_status(:unauthorized)
    expect(Account.count).to eq(1)
  end

  it "パスコードは8文字以上で、平文では保存せず、後から上書きできない" do
    post "/api/lock", params: { passcode: "123" }, as: :json
    expect(response).to have_http_status(:bad_request)

    setup_lock
    expect(AppLock.first.passcode_digest).not_to include(passcode)

    post "/api/lock", params: { passcode: "another-9137" }, as: :json
    expect(response).to have_http_status(:conflict)
  end

  it "5回間違えると5分間は正しいパスコードでも開けない" do
    setup_lock

    4.times { post "/api/unlock", params: { passcode: "wrong-pass-0" }, as: :json }
    expect(response).to have_http_status(:unauthorized)
    post "/api/unlock", params: { passcode: "wrong-pass-0" }, as: :json
    expect(response).to have_http_status(:too_many_requests)
    post "/api/unlock", params: { passcode: }, as: :json
    expect(response).to have_http_status(:too_many_requests)

    travel 6.minutes do
      post "/api/unlock", params: { passcode: }, as: :json
      expect(response).to have_http_status(:ok)
    end
  end

  it "トークンは30分で使えなくなる" do
    headers = setup_lock

    travel 31.minutes do
      get "/api/accounts", headers: headers
      expect(response).to have_http_status(:unauthorized)
    end
  end

  it "残高と、これからの予定を分けて返す" do
    headers = setup_lock
    post "/api/accounts", params: { name: "生活費", openingBalance: 100_000 }, headers:, as: :json
    id = response.parsed_body["id"]

    [
      [ Date.current - 1, "out", 30_000 ], [ Date.current, "in", 5_000 ],
      [ Date.current + 1, "out", 80_000 ], [ Date.current + 2, "in", 200_000 ]
    ].each do |date, direction, amount|
      post "/api/accounts/#{id}/entries",
        params: { date: date.iso8601, direction:, amount:, memo: "" }, headers:, as: :json
      expect(response).to have_http_status(:created)
    end

    get "/api/accounts", headers: headers
    expect(response.parsed_body.first).to include(
      "balance" => 75_000, "scheduledOut" => 80_000, "scheduledIn" => 200_000, "projected" => 195_000
    )
  end

  it "パスコード、口座名、金額、メモをログに残さない" do
    log = StringIO.new
    sink = ActiveSupport::Logger.new(log)
    Rails.logger.broadcast_to(sink)

    headers = setup_lock
    post "/api/accounts", params: { name: "秘密の口座", openingBalance: 7_654_321 }, headers:, as: :json
    post "/api/accounts/#{response.parsed_body['id']}/entries",
      params: { date: Date.current.iso8601, direction: "out", amount: 8_765, memo: "内緒の支払い" },
      headers:, as: :json
    get "/api/accounts", headers: headers
    Rails.logger.stop_broadcasting_to(sink)

    expect(log.string).to include("/api/accounts")
    expect(log.string).not_to match(/#{passcode}|秘密の口座|7654321|8765|内緒の支払い/)
  end

  it "口座名と最初の残高を直せる。明細は残り、不正な値は断る" do
    headers = setup_lock
    account = user.accounts.create!(name: "A", opening_balance: 1_000)
    account.entries.create!(date: Date.current, direction: "out", amount: 300)

    put "/api/accounts/#{account.id}", params: { name: "B", openingBalance: "5000" }, headers:, as: :json
    expect(response.parsed_body).to include("name" => "B", "openingBalance" => 5_000, "balance" => 4_700)

    [ "", "-1", "abc" ].each do |value|
      put "/api/accounts/#{account.id}", params: { name: "B", openingBalance: value }, headers:, as: :json
      expect(response).to have_http_status(:bad_request)
    end
    expect(account.reload).to have_attributes(opening_balance: 5_000, entries: have_attributes(size: 1))
  end

  it "別の口座の明細は操作できない" do
    headers = setup_lock
    first = user.accounts.create!(name: "A")
    second = user.accounts.create!(name: "B")
    entry = first.entries.create!(date: Date.current, direction: "in", amount: 1)

    delete "/api/accounts/#{second.id}/entries/#{entry.id}", headers: headers

    expect(response).to have_http_status(:not_found)
    expect(AccountEntry.count).to eq(1)
  end

  it "推測されやすいパスコードは設定できない" do
    [ "000000000", "12345678", "abcdefgh", "password123", "aaaaaaa1", "taro2026x" ].each do |weak|
      post "/api/lock", params: { passcode: weak }, as: :json
      expect(response).to have_http_status(:bad_request), weak
    end
    expect(AppLock.count).to eq(0)
  end

  it "ロックすると、発行済みのトークンはすぐに使えなくなる" do
    headers = setup_lock

    delete "/api/unlock"
    get "/api/accounts", headers: headers

    expect(response).to have_http_status(:unauthorized)
  end

  it "今のパスコードを確認して変更できる" do
    setup_lock

    put "/api/lock", params: { currentPasscode: "wrong-pass-0", passcode: "sora-7305-umi" }, as: :json
    expect(response).to have_http_status(:bad_request)

    put "/api/lock", params: { currentPasscode: passcode, passcode: "sora-7305-umi" }, as: :json
    expect(response).to have_http_status(:no_content)
    post "/api/unlock", params: { passcode: "sora-7305-umi" }, as: :json
    expect(response).to have_http_status(:ok)
  end

  it "忘れたパスコードは、ログインのパスワードで再設定でき、口座は残る" do
    setup_lock
    user.accounts.create!(name: "生活費")

    post "/api/lock/reset", params: { currentPassword: "wrong", passcode: "sora-7305-umi" }, as: :json
    expect(response).to have_http_status(:bad_request)

    post "/api/lock/reset", params: { currentPassword: SignUp::PASSWORD, passcode: "sora-7305-umi" }, as: :json
    expect(response).to have_http_status(:no_content)
    post "/api/unlock", params: { passcode: "sora-7305-umi" }, as: :json
    expect(response).to have_http_status(:ok)
    expect(user.accounts.count).to eq(1)
  end

  it "新しいパスコードが空欄なら、変更を成功にしない" do
    setup_lock

    put "/api/lock", params: { currentPasscode: passcode, passcode: "" }, as: :json

    expect(response).to have_http_status(:bad_request)
    expect(response.parsed_body["errors"]).to have_key("passcode")
  end
end
