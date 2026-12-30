# ホームに表示する現在の残高の設定。利用者ごとに1件だけ持つ
class BalanceSetting < ApplicationRecord
  belongs_to :user

  self.filter_attributes = %i[opening_balance]

  validates :opening_balance, numericality: { only_integer: true, message: "残高が正しくありません" }

  # 今日までの収入 − 支出。先の日付の記録は含めない
  def recorded_total
    totals = user.transactions.where(date: ..Date.current).group(:type).sum(:amount)
    totals.fetch("income", 0).to_i - totals.fetch("expense", 0).to_i
  end

  def current_balance
    opening_balance + recorded_total
  end

  # 入力された「今の残高」に合うように、始めの残高を逆算する
  def current_balance=(balance)
    self.opening_balance = balance - recorded_total
  end
end
