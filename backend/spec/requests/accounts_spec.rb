require "rails_helper"

RSpec.describe "口座のAPI", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:passcode) { "246810" }

  def setup_lock
    post "/api/lock", params: { passcode: }, as: :json
    { "Authorization" => "Bearer #{response.parsed_body['token']}" }
  end

  it "パスコードがないと読み書きできない" do
    setup_lock
    account = Account.create!(name: "生活費", opening_balance: 1000)

    get "/api/accounts"
    expect(response).to have_http_status(:unauthorized)
    expect(response.body).not_to include("生活費")

    get "/api/accounts", headers: { "Authorization" => "Bearer wrong" }
    expect(response).to have_http_status(:unauthorized)

    delete "/api/accounts/#{account.id}"
    expect(response).to have_http_status(:unauthorized)
    expect(Account.count).to eq(1)
  end

  it "パスコードは6文字以上で、平文では保存せず、後から上書きできない" do
    post "/api/lock", params: { passcode: "123" }, as: :json
    expect(response).to have_http_status(:bad_request)

    setup_lock
    expect(AppLock.first.passcode_digest).not_to include(passcode)

    post "/api/lock", params: { passcode: "999999" }, as: :json
    expect(response).to have_http_status(:conflict)
  end

  it "5回間違えると5分間は正しいパスコードでも開けない" do
    setup_lock

    4.times { post "/api/unlock", params: { passcode: "000000" }, as: :json }
    expect(response).to have_http_status(:unauthorized)
    post "/api/unlock", params: { passcode: "000000" }, as: :json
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

  it "別の口座の明細は操作できない" do
    headers = setup_lock
    first = Account.create!(name: "A")
    second = Account.create!(name: "B")
    entry = first.entries.create!(date: Date.current, direction: "in", amount: 1)

    delete "/api/accounts/#{second.id}/entries/#{entry.id}", headers: headers

    expect(response).to have_http_status(:not_found)
    expect(AccountEntry.count).to eq(1)
  end
end
