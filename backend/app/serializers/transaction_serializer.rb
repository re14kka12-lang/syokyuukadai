class TransactionSerializer
  def initialize(transaction)
    @transaction = transaction
  end

  def as_json(*)
    t = @transaction
    {
      id: t.id, date: t.date.iso8601, type: t.type, amount: t.amount,
      categoryId: t.category_id, categoryName: t.category.name, categoryColor: t.category.color,
      memo: t.memo, createdAt: t.created_at.iso8601(3)
    }
  end
end
