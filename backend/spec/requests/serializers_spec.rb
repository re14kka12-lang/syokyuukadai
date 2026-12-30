require "rails_helper"

RSpec.describe "APIの応答の項目", type: :request do
  let!(:user) { sign_up }
  let(:category) { user.categories.find_by!(name: "食費") }

  def keys(body = response.parsed_body) = body.keys

  it "カテゴリと収支は、決めた項目だけを返す" do
    category_keys = %w[id name type color]
    transaction_keys = %w[id date type amount categoryId categoryName categoryColor memo createdAt]
    body = { date: "2026-12-25", type: "expense", amount: 100, categoryId: category.id }

    get "/api/categories"
    expect(keys(response.parsed_body.first)).to eq(category_keys)
    post "/api/categories", params: { name: "医療費", type: "expense" }, as: :json
    expect(keys).to eq(category_keys)

    post "/api/transactions", params: body, as: :json
    expect(keys).to eq(transaction_keys)
    id = response.parsed_body["id"]
    put "/api/transactions/#{id}", params: body, as: :json
    expect(keys).to eq(transaction_keys)
    get "/api/transactions/#{id}"
    expect(keys).to eq(transaction_keys)
    get "/api/transactions", params: { month: "2026-12" }
    expect(keys(response.parsed_body.first)).to eq(transaction_keys)
  end

  it "口座と明細は、決めた項目だけを返す" do
    account_keys = %w[id name openingBalance balance scheduledIn scheduledOut projected entries]
    entry_keys = %w[id date direction amount memo scheduled]
    post "/api/lock", params: { passcode: "kuma-4821-mori" }, as: :json
    headers = { "Authorization" => "Bearer #{response.parsed_body['token']}" }

    post "/api/accounts", params: { name: "生活費", openingBalance: 0 }, headers:, as: :json
    expect(keys).to eq(account_keys)
    id = response.parsed_body["id"]
    post "/api/accounts/#{id}/entries",
      params: { date: "2026-12-25", direction: "in", amount: 100 }, headers:, as: :json
    expect(keys).to eq(entry_keys)
    get "/api/accounts", headers: headers
    expect(keys(response.parsed_body.first)).to eq(account_keys)
    expect(keys(response.parsed_body.first["entries"].first)).to eq(entry_keys)
  end
end
