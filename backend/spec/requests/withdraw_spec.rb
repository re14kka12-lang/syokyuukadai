require "rails_helper"

RSpec.describe "退会", type: :request do
  def add_data(user)
    category = user.categories.first
    user.transactions.create!(date: Date.current, type: category.type, amount: 1, category:)
    user.accounts.create!(name: "生活費").entries.create!(date: Date.current, direction: "in", amount: 1)
    BalanceSetting.create!(user:, opening_balance: 0)
    AppLock.create!(user:, passcode: "kuma-4821-mori")
  end

  it "パスワードを確認して、本人の記録だけをすべて消す" do
    other = sign_up("hanako@example.com")
    add_data(other)
    user = sign_up
    add_data(user)

    post "/api/me/withdraw", params: { currentPassword: "wrong" }, as: :json
    expect(response).to have_http_status(:bad_request)
    expect(User.count).to eq(2)

    post "/api/me/withdraw", params: { currentPassword: SignUp::PASSWORD }, as: :json
    expect(response).to have_http_status(:no_content)

    expect(User.pluck(:id)).to eq([ other.id ])
    [ Transaction, Account, BalanceSetting, AppLock, Session ].each do |model|
      expect(model.pluck(:user_id)).to eq([ other.id ]), model.name
    end
    expect(Category.distinct.pluck(:user_id)).to eq([ other.id ])
    expect(AccountEntry.count).to eq(1)
    get "/api/me"
    expect(response).to have_http_status(:unauthorized)
  end
end
