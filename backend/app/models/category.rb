class Category < ApplicationRecord
  TYPES = %w[income expense].freeze

  # type 列を継承(STI)ではなく「収入・支出の区分」として使う
  self.inheritance_column = nil

  has_many :transactions, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.strip }

  validates :type, inclusion: { in: TYPES, message: "種類を選んでください" }
  validates :name,
    presence: { message: "カテゴリ名を入力してください" },
    length: { maximum: 20, message: "カテゴリ名は20文字以内で入力してください" },
    uniqueness: { scope: :type, message: "同じ名前のカテゴリがあります" }

  def as_json(*)
    { id:, name:, type: }
  end
end
