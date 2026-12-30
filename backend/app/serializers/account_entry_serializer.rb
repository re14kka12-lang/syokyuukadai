class AccountEntrySerializer
  def initialize(entry)
    @entry = entry
  end

  def as_json(*)
    e = @entry
    { id: e.id, date: e.date.iso8601, direction: e.direction, amount: e.amount, memo: e.memo,
      scheduled: e.date > Date.current }
  end
end
