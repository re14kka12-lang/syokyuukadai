class Transaction < ApplicationRecord
  MAX_AMOUNT = 999_999_999

  self.inheritance_column = nil

  belongs_to :user
  belongs_to :category, optional: true

  attribute :memo, :string, default: ""

  validates :type, inclusion: { in: Category::TYPES, message: "種類を選んでください" }
  validates :amount, numericality: {
    only_integer: true,
    in: 1..MAX_AMOUNT,
    message: "金額は1以上#{MAX_AMOUNT.to_fs(:delimited)}以下の整数で入力してください"
  }
  validates :memo, length: { maximum: 100, message: "メモは100文字以内で入力してください" }
  validate :date_must_exist
  validate :category_must_match_type

  # nil..nil は全期間
  scope :in_range, ->(range) { range.begin ? where(date: range) : all }

  def memo=(value)
    super(value.to_s)
  end

  def as_json(*)
    {
      id:, date: date.iso8601, type:, amount:,
      categoryId: category_id, categoryName: category.name, categoryColor: category.color,
      memo:, createdAt: created_at.iso8601(3)
    }
  end

  private

  # "2026-02-30" のような実在しない日付は nil になる
  def date_must_exist
    return if date && date_before_type_cast.to_s.match?(/\A\d{4}-\d{2}-\d{2}\z/)

    errors.add(:date, "日付を入力してください")
  end

  def category_must_match_type
    return if category && category.user_id == user_id && category.type == type

    errors.add(:category_id, "カテゴリを選んでください")
  end
end
