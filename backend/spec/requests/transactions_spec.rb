require "rails_helper"

RSpec.describe "収支のAPI", type: :request do
  let!(:user) { sign_up }
  let(:food) { user.categories.find_by!(name: "食費") }
  let(:salary) { user.categories.find_by!(name: "給与") }
  let(:valid) { { date: "2026-12-25", type: "expense", amount: 800, categoryId: food.id, memo: "昼ごはん" } }

  def create_transaction(attributes = {})
    post "/api/transactions", params: valid.merge(attributes), as: :json
    response.parsed_body
  end

  it "収支を登録する" do
    body = create_transaction

    expect(response).to have_http_status(:created)
    expect(body).to include("date" => "2026-12-25", "amount" => 800, "categoryName" => "食費")
  end

  it "不正な入力は項目ごとの理由を返し、保存しない" do
    body = create_transaction(date: "2026-02-30", amount: 1.5, categoryId: salary.id, memo: "あ" * 101)

    expect(response).to have_http_status(:bad_request)
    expect(body["errors"].keys).to contain_exactly("date", "amount", "categoryId", "memo")
    expect(Transaction.count).to eq(0)
  end

  it "金額は1以上999,999,999以下を受け付ける" do
    [ 0, -1, 1_000_000_000, nil, "abc" ].each do |amount|
      create_transaction(amount:)
      expect(response).to have_http_status(:bad_request), "amount=#{amount.inspect}"
    end
    [ 1, 999_999_999 ].each do |amount|
      create_transaction(amount:)
      expect(response).to have_http_status(:created), "amount=#{amount}"
    end
  end

  it "JSON以外の書き込みは受け付けない" do
    post "/api/transactions", params: valid

    expect(response).to have_http_status(:unsupported_media_type)
    expect(Transaction.count).to eq(0)
  end

  it "月の明細を、日付と登録の新しい順で返し、絞り込める" do
    create_transaction(date: "2026-12-01", memo: "パン")
    create_transaction(date: "2026-12-31", memo: "ハンバーガー")
    create_transaction(date: "2026-12-31", memo: "100%ジュース")
    create_transaction(date: "2026-11-30", memo: "先月")

    get "/api/transactions", params: { month: "2026-12" }
    expect(response.parsed_body.pluck("memo")).to eq(%w[100%ジュース ハンバーガー パン])

    get "/api/transactions", params: { month: "2026-12", q: "%" }
    expect(response.parsed_body.pluck("memo")).to eq(%w[100%ジュース])

    get "/api/transactions", params: { month: "2026-12", q: "ハン" }
    expect(response.parsed_body.pluck("memo")).to eq(%w[ハンバーガー])

    get "/api/transactions", params: { month: "2026-12", categoryId: salary.id }
    expect(response.parsed_body).to eq([])
  end

  it "月の形式が違えば400を返す" do
    get "/api/transactions", params: { month: "2026-13" }

    expect(response).to have_http_status(:bad_request)
  end

  it "編集しても登録日時は変わらず、削除できる" do
    created = create_transaction

    put "/api/transactions/#{created['id']}", params: valid.merge(amount: 900), as: :json
    expect(response.parsed_body).to include("amount" => 900, "createdAt" => created["createdAt"])

    delete "/api/transactions/#{created['id']}"
    expect(response).to have_http_status(:no_content)

    get "/api/transactions/#{created['id']}"
    expect(response).to have_http_status(:not_found)
  end

  it "半年、1年、全期間をまとめて集計する" do
    { "2024-05-10" => 1, "2025-12-31" => 10, "2026-01-01" => 100,
      "2026-07-01" => 1000, "2026-12-31" => 10_000 }.each { |date, amount| create_transaction(date:, amount:) }

    { "1" => 10_000, "6" => 11_000, "12" => 11_100, "all" => 11_111 }.each do |period, expense|
      get "/api/summary", params: { month: "2026-12", period: }
      expect(response.parsed_body["expense"]).to eq(expense), "period=#{period}"
    end
    expect(response.parsed_body["monthly"].pluck("month").values_at(0, -1)).to eq(%w[2024-05 2026-12])

    get "/api/summary", params: { month: "2026-12", period: "6" }
    expect(response.parsed_body["monthly"].pluck("month", "expense").first(2))
      .to eq([ [ "2026-07", 1000 ], [ "2026-08", 0 ] ])

    get "/api/transactions", params: { month: "2026-12", period: "12" }
    expect(response.parsed_body.size).to eq(3)

    get "/api/summary", params: { month: "2026-12", period: "3" }
    expect(response).to have_http_status(:bad_request)
  end

  it "月の合計とカテゴリ別の支出を返す" do
    daily = user.categories.find_by!(name: "日用品")
    create_transaction(amount: 800)
    create_transaction(amount: 2000, categoryId: daily.id)
    create_transaction(type: "income", amount: 1000, categoryId: salary.id)

    get "/api/summary", params: { month: "2026-12" }

    expect(response.parsed_body).to include("income" => 1000, "expense" => 2800, "balance" => -1800)
    expect(response.parsed_body["expenseByCategory"].pluck("name", "amount"))
      .to eq([ [ "日用品", 2000 ], [ "食費", 800 ] ])
  end

  it "日付は1900年から2100年まで" do
    %w[1899-12-31 2101-01-01].each do |date|
      create_transaction(date:)
      expect(response).to have_http_status(:bad_request), date
    end

    %w[1900-01-01 2100-12-31].each do |date|
      create_transaction(date:)
      expect(response).to have_http_status(:created), date
    end
  end

  it "limit を指定すると、新しい順に先頭だけを返す" do
    %w[2026-12-01 2026-12-03 2026-12-02].each { |date| create_transaction(date:) }

    get "/api/transactions", params: { month: "2026-12", limit: 2 }
    expect(response.parsed_body.pluck("date")).to eq(%w[2026-12-03 2026-12-02])

    get "/api/transactions", params: { month: "2026-12", limit: "0" }
    expect(response).to have_http_status(:bad_request)
  end
end
