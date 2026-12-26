# 初期カテゴリ。カテゴリが1件もないときだけ登録する
if Category.none?
  {
    "expense" => %w[食費 日用品 交通費 娯楽 固定費 その他],
    "income" => %w[給与 その他]
  }.each do |type, names|
    names.each { |name| Category.create!(type:, name:) }
  end
end
