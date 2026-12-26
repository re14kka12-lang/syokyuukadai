class AccountEntry < ApplicationRecord
  belongs_to :account

  self.filter_attributes = %i[amount memo]

  validates :direction, inclusion: { in: %w[in out], message: "入金か出金を選んでください" }
  validates :amount, numericality: {
    only_integer: true,
    in: 1..Transaction::MAX_AMOUNT,
    message: "金額は1以上999,999,999以下の整数で入力してください"
  }
  validates :memo, length: { maximum: 100, message: "メモは100文字以内で入力してください" }
  validate :date_must_exist

  def memo=(value)
    super(value.to_s)
  end

  def signed_amount
    direction == "in" ? amount : -amount
  end

  def as_json(*)
    { id:, date: date.iso8601, direction:, amount:, memo:, scheduled: date > Date.current }
  end

  private

  def date_must_exist
    return if date && date_before_type_cast.to_s.match?(/\A\d{4}-\d{2}-\d{2}\z/)

    errors.add(:date, "日付を入力してください")
  end
end
