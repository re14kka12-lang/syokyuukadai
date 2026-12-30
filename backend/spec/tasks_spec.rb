require "rails_helper"
require "rake"

RSpec.describe "管理用のコマンド" do
  before(:all) { Rails.application.load_tasks unless Rake::Task.task_defined?("users:claim_legacy") }

  def run(task, email)
    ENV["EMAIL"] = email
    Rake::Task[task].tap(&:reenable).invoke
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

    expect { run("users:claim_legacy", "taro@example.com") }.to output(/transactions: 1件/).to_stdout

    expect(user.categories.pluck(:name)).to eq(%w[食費])
    expect(user.transactions.sum(:amount)).to eq(800)
  end

  it "招待、取り消し、利用者の削除ができる" do
    expect { run("invites:add", " Hanako@example.com ") }.to output(/招待しました/).to_stdout
    expect(Invitation.pluck(:email)).to eq(%w[hanako@example.com])
    expect { run("invites:remove", "hanako@example.com") }.to output(/取り消しました/).to_stdout
    expect(Invitation.count).to eq(0)

    User.create!(email: "taro@example.com", password: "Sakura-2026-pass", recovery_code: "abc")
    expect { run("users:remove", "taro@example.com") }.to output(/削除しました/).to_stdout
    expect(User.count).to eq(0)
  end
end
