# 利用者1人分の記録を書き出し、書き出した内容から戻す
class Backup
  VERSION = 1
  LIMITS = { "categories" => 500, "transactions" => 50_000, "accounts" => 100, "entries" => 50_000 }.freeze

  class Invalid < StandardError; end

  def initialize(user)
    @user = user
  end

  def export
    setting = @user.balance_setting
    {
      version: VERSION,
      exportedAt: Time.current.iso8601,
      categories: @user.categories.order(:id).map { CategorySerializer.new(_1).as_json },
      transactions: @user.transactions.order(:id).map do |t|
        { date: t.date.iso8601, type: t.type, amount: t.amount, categoryId: t.category_id,
          memo: t.memo, createdAt: t.created_at.iso8601(6) }
      end,
      balanceSetting: setting && { openingBalance: setting.opening_balance },
      accounts: @user.accounts.includes(:entries).order(:id).map do |account|
        {
          name: account.name, openingBalance: account.opening_balance,
          entries: account.entries.sort_by(&:id).map do |e|
            { date: e.date.iso8601, direction: e.direction, amount: e.amount, memo: e.memo,
              createdAt: e.created_at.iso8601(6) }
          end
        }
      end
    }
  end

  # 今の記録をすべて消して、置き換える。1件でも不正があれば何も変えない
  def restore!(data)
    raise Invalid unless data.is_a?(Hash) && data["version"] == VERSION

    @user.with_lock do
      delete_all
      ids = restore_categories(list(data, "categories"))
      restore_transactions(list(data, "transactions"), ids)
      restore_balance(data["balanceSetting"])
      restore_accounts(list(data, "accounts"))
    end
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique, ActiveModel::RangeError, ArgumentError
    raise Invalid
  end

  private

  def list(data, key)
    items = data[key]
    raise Invalid unless items.is_a?(Array) && items.size <= LIMITS.fetch(key) && items.all?(Hash)

    items
  end

  def delete_all
    @user.transactions.delete_all(:delete_all)
    AccountEntry.where(account_id: @user.accounts.select(:id)).delete_all
    Account.where(user: @user).delete_all
    Category.where(user: @user).delete_all
    BalanceSetting.where(user: @user).delete_all
  end

  # 書き出したときの番号と、新しい番号の対応を返す
  def restore_categories(items)
    items.to_h do |item|
      category = Category.create!(user: @user, name: item["name"].to_s, type: item["type"], color: item["color"])
      [ item["id"], category.id ]
    end
  end

  def restore_transactions(items, ids)
    items.each do |item|
      Transaction.create!(
        user: @user, date: item["date"], type: item["type"], amount: item["amount"],
        category_id: ids[item["categoryId"]], memo: item["memo"], created_at: time(item["createdAt"])
      )
    end
  end

  def restore_balance(item)
    return if item.nil?
    raise Invalid unless item.is_a?(Hash) && item["openingBalance"].is_a?(Integer)

    BalanceSetting.create!(user: @user, opening_balance: item["openingBalance"])
  end

  def restore_accounts(items)
    total = 0
    items.each do |item|
      account = Account.create!(user: @user, name: item["name"].to_s, opening_balance: item["openingBalance"])
      entries = list(item, "entries")
      raise Invalid if (total += entries.size) > LIMITS.fetch("entries")

      entries.each do |entry|
        account.entries.create!(
          date: entry["date"], direction: entry["direction"], amount: entry["amount"],
          memo: entry["memo"], created_at: time(entry["createdAt"])
        )
      end
    end
  end

  def time(value)
    Time.iso8601(value.to_s)
  end
end
