require "rails_helper"
require "rake"

RSpec.describe "users:claim_legacy" do
  before(:all) { Rails.application.load_tasks unless Rake::Task.task_defined?("users:claim_legacy") }

  def claim(email)
    ENV["EMAIL"] = email
    Rake::Task["users:claim_legacy"].tap(&:reenable).invoke
  ensure
    ENV.delete("EMAIL")
  end

  it "ログイン機能を追加する前の記録を引き継ぐ" do
    user = User.create!(email: "taro@example.com", password: "Sakura-2026-pass", recovery_code: "abc")
    Category.create_defaults!(user)
    # 前の記録は user_id が空
    Category.insert!({ name: "食費", type: "expense", color: "#e8590c" })
    old = Category.find_by!(user_id: nil)
    Transaction.insert!({ date: Date.current, type: "expense", amount: 800, category_id: old.id, created_at: Time.current })

    expect { claim("taro@example.com") }.to output(/transactions: 1件/).to_stdout

    expect(user.categories.pluck(:name)).to eq(%w[食費])
    expect(user.transactions.sum(:amount)).to eq(800)
  end
end
