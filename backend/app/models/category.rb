class Category < ApplicationRecord
  TYPES = %w[income expense].freeze

  # 画面の色の選択肢(frontend/src/lib/colors.ts)とそろえる
  COLORS = %w[
    #e8590c #2f9e44 #1971c2 #ae3ec9 #c92a2a #0c8599
    #f08c00 #6741d9 #c2255c #5c940d #495057 #8d5524
  ].freeze

  # type 列を継承(STI)ではなく「収入・支出の区分」として使う
  self.inheritance_column = nil

  # 利用者を登録したときに用意するカテゴリ
  DEFAULTS = {
    "expense" => %w[食費 日用品 交通費 娯楽 固定費 その他 インテリア 雑費 ローン],
    "income" => %w[給与 その他]
  }.freeze

  belongs_to :user
  has_many :transactions, dependent: :restrict_with_error

  def self.create_defaults!(user)
    DEFAULTS.each do |type, names|
      names.each { |name| user.categories.create!(type:, name:) }
    end
  end

  normalizes :name, with: ->(name) { name.strip }

  # 色の指定がなければ、使われている数が少ない色を選ぶ
  before_validation :assign_color, on: :create

  validates :type, inclusion: { in: TYPES, message: "種類を選んでください" }
  validates :name,
    presence: { message: "カテゴリ名を入力してください" },
    length: { maximum: 20, message: "カテゴリ名は20文字以内で入力してください" },
    uniqueness: { scope: %i[user_id type], message: "同じ名前のカテゴリがあります" }
  validates :color, inclusion: { in: COLORS, message: "色を選んでください" }

  def as_json(*)
    { id:, name:, type:, color: }
  end

  private

  def assign_color
    # 初期値と同じ色を指定すると color_changed? が false になるため、指定の有無で判定する
    return if color_came_from_user?

    used = Category.where(user_id:).group(:color).count
    self.color = COLORS.min_by { |candidate| used.fetch(candidate, 0) }
  end
end
