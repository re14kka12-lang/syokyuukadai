require "rails_helper"

RSpec.describe "バックアップのAPI", type: :request do
  let!(:user) { sign_up }
  let(:password) { { currentPassword: SignUp::PASSWORD } }

  before do
    food = user.categories.find_by!(name: "食費")
    user.transactions.create!(date: Date.current, type: "expense", amount: 800, category: food, memo: "昼")
    BalanceSetting.create!(user:, opening_balance: -100)
    user.accounts.create!(name: "生活費", opening_balance: 1000)
      .entries.create!(date: Date.current, direction: "out", amount: 30, memo: "手数料")
  end

  def export
    post "/api/backup/export", params: password, as: :json
    response.parsed_body
  end

  def contents
    export.except("exportedAt", "categories", "transactions")
      .merge("memos" => Transaction.where(user:).map { [ _1.memo, _1.amount, _1.category.name ] })
  end

  it "書き出した内容から元に戻せる" do
    data = export
    before = contents
    user.transactions.delete_all(:delete_all)

    post "/api/backup/restore", params: password.merge(backup: data), as: :json

    expect(response).to have_http_status(:no_content)
    expect(contents).to eq(before)
  end

  it "不正な内容が混じっていれば、何も変えない" do
    broken = export
    broken["transactions"][0]["amount"] = -1

    [ broken, {}, { "version" => 1, "categories" => "x" }, nil ].each do |backup|
      post "/api/backup/restore", params: password.merge(backup:), as: :json
      expect(response).to have_http_status(:bad_request), backup.inspect
    end
    expect(user.transactions.count).to eq(1)
    expect(user.accounts.count).to eq(1)
  end

  it "パスワードと、設定していればパスコードが必要" do
    post "/api/backup/export", params: { currentPassword: "wrong" }, as: :json
    expect(response).to have_http_status(:bad_request)

    AppLock.create!(user:, passcode: "kuma-4821-mori")
    post "/api/backup/export", params: password, as: :json
    expect(response).to have_http_status(:bad_request)
    expect(response.body).not_to include("生活費")

    post "/api/backup/export", params: password.merge(passcode: "kuma-4821-mori"), as: :json
    expect(response).to have_http_status(:ok)
  end
end
