class AddColorToCategories < ActiveRecord::Migration[8.1]
  COLORS = %w[
    #e8590c #2f9e44 #1971c2 #ae3ec9 #c92a2a #0c8599
    #f08c00 #6741d9 #c2255c #5c940d #495057 #8d5524
  ].freeze

  def up
    add_column :categories, :color, :string, limit: 7, null: false, default: "#495057"

    # すでにあるカテゴリには、登録順に違う色を割り当てる
    select_values("SELECT id FROM categories ORDER BY id").each_with_index do |id, index|
      execute "UPDATE categories SET color = '#{COLORS[index % COLORS.size]}' WHERE id = #{id.to_i}"
    end
  end

  def down
    remove_column :categories, :color
  end
end
