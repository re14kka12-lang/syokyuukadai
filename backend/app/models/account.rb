class Account < ApplicationRecord
  belongs_to :user
  has_many :entries, class_name: "AccountEntry", dependent: :delete_all

  self.filter_attributes = %i[name opening_balance]

  normalizes :name, with: ->(name) { name.strip }

  validates :name,
    presence: { message: "口座名を入力してください" },
    length: { maximum: 30, message: "口座名は30文字以内で入力してください" },
    uniqueness: { scope: :user_id, message: "同じ名前の口座があります" }
  validates :opening_balance, numericality: {
    only_integer: true,
    in: 0..Transaction::MAX_AMOUNT,
    message: "最初の残高は0以上999,999,999以下の整数で入力してください"
  }

  # 今日までの分が現在の残高。先の日付は「予定」として分ける
  def as_json(*)
    past, future = entries.sort_by { [ _1.date, _1.created_at, _1.id ] }.partition { _1.date <= Date.current }
    balance = opening_balance + past.sum(&:signed_amount)
    scheduled_in, scheduled_out = future.partition { _1.direction == "in" }.map { _1.sum(&:amount) }

    {
      id:, name:, openingBalance: opening_balance, balance:,
      scheduledIn: scheduled_in, scheduledOut: scheduled_out,
      projected: balance + scheduled_in - scheduled_out,
      entries: (past + future).map(&:as_json)
    }
  end
end
