require "rails_helper"

RSpec.describe "現在の残高のAPI", type: :request do
  let!(:user) { sign_up }
  let(:food) { user.categories.find_by!(name: "食費") }

  def spend(amount, date = Date.current)
    user.transactions.create!(date:, type: "expense", amount:, category: food)
  end

  it "設定前は残高を返さない" do
    get "/api/balance"

    expect(response.parsed_body).to eq("configured" => false, "balance" => nil)
  end

  it "入力した金額が今の残高になり、その後の記録で増減する" do
    spend(3000)

    put "/api/balance", params: { balance: "50000" }, as: :json
    expect(response.parsed_body["balance"]).to eq(50_000)

    spend(1000)
    spend(9999, Date.current + 1)
    get "/api/balance"
    expect(response.parsed_body["balance"]).to eq(49_000)

    put "/api/balance", params: { balance: 20_000 }, as: :json
    expect(response.parsed_body["balance"]).to eq(20_000)
    expect(BalanceSetting.count).to eq(1)
  end

  it "不正な値は保存しない" do
    [ "", "-1", "1.5", "abc", "1000000000" ].each do |balance|
      put "/api/balance", params: { balance: }, as: :json
      expect(response).to have_http_status(:bad_request), balance.inspect
    end
    expect(BalanceSetting.count).to eq(0)
  end
end
