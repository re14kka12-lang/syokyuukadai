require "rails_helper"

RSpec.describe "利用者ごとのデータの分離", type: :request do
  it "ほかの利用者のデータは見えず、操作もできない" do
    other = sign_up("hanako@example.com")
    category = other.categories.find_by!(name: "食費")
    transaction = other.transactions.create!(date: Date.current, type: "expense", amount: 500, category:, memo: "秘密")
    account = other.accounts.create!(name: "花子の口座")

    me = sign_up
    post "/api/lock", params: { passcode: "kuma-4821-mori" }, as: :json
    headers = { "Authorization" => "Bearer #{response.parsed_body['token']}" }

    get "/api/transactions", params: { month: Date.current.strftime("%Y-%m") }
    expect(response.parsed_body).to eq([])
    get "/api/summary", params: { period: "all" }
    expect(response.parsed_body["expense"]).to eq(0)
    get "/api/accounts", headers: headers
    expect(response.parsed_body).to eq([])

    get "/api/transactions/#{transaction.id}"
    expect(response).to have_http_status(:not_found)
    delete "/api/transactions/#{transaction.id}"
    expect(response).to have_http_status(:not_found)
    put "/api/categories/#{category.id}", params: { name: "改ざん" }, as: :json
    expect(response).to have_http_status(:not_found)
    delete "/api/accounts/#{account.id}", headers: headers
    expect(response).to have_http_status(:not_found)

    # 他人のカテゴリ番号を指定して記録することもできない
    post "/api/transactions",
      params: { date: Date.current.iso8601, type: "expense", amount: 1, categoryId: category.id }, as: :json
    expect(response).to have_http_status(:bad_request)
    expect(me.transactions.count).to eq(0)
    expect(category.reload.name).to eq("食費")
  end
end
