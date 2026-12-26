# ホームに表示する現在の残高の設定。1件だけ持つ
class BalanceSetting < ApplicationRecord
  self.filter_attributes = %i[opening_balance]

  # 今日までの収入 − 支出。先の日付の記録は含めない
  def self.recorded_total
    totals = Transaction.where(date: ..Date.current).group(:type).sum(:amount)
    totals.fetch("income", 0).to_i - totals.fetch("expense", 0).to_i
  end

  def current_balance
    opening_balance + self.class.recorded_total
  end

  # 入力された「今の残高」に合うように、始めの残高を逆算する
  def current_balance=(balance)
    self.opening_balance = balance - self.class.recorded_total
  end
end
