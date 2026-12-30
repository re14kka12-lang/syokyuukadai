# 口座と明細に、残高の計算を付けて返す
class AccountSerializer
  def initialize(account)
    @account = account
  end

  # 今日までの分が現在の残高。先の日付は「予定」として分ける
  def as_json(*)
    past, future = @account.entries.sort_by { [ _1.date, _1.created_at, _1.id ] }
                           .partition { _1.date <= Date.current }
    balance = @account.opening_balance + past.sum(&:signed_amount)
    scheduled_in, scheduled_out = future.partition { _1.direction == "in" }.map { _1.sum(&:amount) }

    {
      id: @account.id, name: @account.name, openingBalance: @account.opening_balance, balance:,
      scheduledIn: scheduled_in, scheduledOut: scheduled_out,
      projected: balance + scheduled_in - scheduled_out,
      entries: (past + future).map { AccountEntrySerializer.new(_1).as_json }
    }
  end
end
