require "rails_helper"

RSpec.describe "カテゴリのAPI", type: :request do
  let!(:user) { sign_up }

  before { user.categories.delete_all }

  def create_category(name, type = "expense")
    post "/api/categories", params: { name:, type: }, as: :json
  end

  it "追加して一覧で返す" do
    create_category(" 医療費 ")
    expect(response).to have_http_status(:created)

    get "/api/categories"
    expect(response.parsed_body.pluck("name")).to eq(%w[医療費])
  end

  it "同じ種類の中では同じ名前を使えない" do
    create_category("その他")
    create_category("その他", "income")
    expect(response).to have_http_status(:created)

    create_category("その他")
    expect(response).to have_http_status(:bad_request)
  end

  it "濁点の有無は別の名前として扱う" do
    create_category("こみ")
    create_category("ごみ")

    expect(response).to have_http_status(:created)
  end

  it "空欄と21文字以上は登録できない" do
    [ "  ", "あ" * 21 ].each do |name|
      create_category(name)
      expect(response).to have_http_status(:bad_request)
    end
  end

  it "違う色を自動で割り当て、選んだ色に変更できる" do
    create_category("本")
    create_category("服")
    first, second = user.categories.order(:id).to_a
    expect(first.color).not_to eq(second.color)

    put "/api/categories/#{first.id}", params: { name: "本", color: "#8d5524" }, as: :json
    expect(response.parsed_body).to include("color" => "#8d5524")

    put "/api/categories/#{first.id}", params: { name: "本", color: "red" }, as: :json
    expect(response).to have_http_status(:bad_request)
  end

  it "名前は変更でき、種類は変わらない" do
    category = user.categories.create!(name: "娯楽", type: "expense")

    put "/api/categories/#{category.id}", params: { name: "趣味", type: "income" }, as: :json

    expect(response.parsed_body).to include("name" => "趣味", "type" => "expense")
  end

  it "指定した色が列の初期値(グレー)でも、そのまま使う" do
    post "/api/categories", params: { name: "医療費", type: "expense", color: "#495057" }, as: :json

    expect(response.parsed_body["color"]).to eq("#495057")
  end

  it "同時の登録で一意制約に当たったら 409 にする" do
    allow_any_instance_of(Category).to receive(:save).and_raise(ActiveRecord::RecordNotUnique)

    create_category("医療費")

    expect(response).to have_http_status(:conflict)
  end
end
