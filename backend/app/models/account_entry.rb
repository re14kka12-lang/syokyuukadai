class AccountEntry < ApplicationRecord
  include Dated

  belongs_to :account

  self.filter_attributes = %i[amount memo]

  validates :direction, inclusion: { in: %w[in out], message: "入金か出金を選んでください" }
  validates :amount, numericality: {
    only_integer: true,
    in: 1..Transaction::MAX_AMOUNT,
    message: "金額は1以上999,999,999以下の整数で入力してください"
  }
  validates :memo, length: { maximum: 100, message: "メモは100文字以内で入力してください" }

  def memo=(value)
    super(value.to_s)
  end

  def signed_amount
    direction == "in" ? amount : -amount
  end

  def as_json(*)
    { id:, date: date.iso8601, direction:, amount:, memo:, scheduled: date > Date.current }
  end
end
