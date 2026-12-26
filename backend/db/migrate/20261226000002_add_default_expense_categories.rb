# すでに使っているデータベースにも、初期カテゴリを追加する
class AddDefaultExpenseCategories < ActiveRecord::Migration[8.1]
  def up
    # 同じ名前がすでにあれば何もしない
    execute <<~SQL
      INSERT IGNORE INTO categories (name, type)
      VALUES ('インテリア', 'expense'), ('雑費', 'expense'), ('ローン', 'expense')
    SQL
  end

  # 収支で使われている可能性があるため、戻すときも削除しない
  def down
  end
end
