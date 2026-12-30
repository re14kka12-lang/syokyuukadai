class CategorySerializer
  def initialize(category)
    @category = category
  end

  def as_json(*)
    { id: @category.id, name: @category.name, type: @category.type, color: @category.color }
  end
end
