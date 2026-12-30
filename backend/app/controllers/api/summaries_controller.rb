class Api::SummariesController < ApplicationController
  include PeriodParam

  MONTH_OF_DATE = Arel.sql("DATE_FORMAT(date, '%Y-%m')")

  def show
    range = date_range or return

    transactions = current_user.transactions.in_range(range)
    totals = transactions.group(:type).sum(:amount)
    income = totals.fetch("income", 0).to_i
    expense = totals.fetch("expense", 0).to_i

    render json: {
      income:, expense:, balance: income - expense,
      expenseByCategory: by_category(transactions),
      monthly: by_month(transactions, range)
    }
  end

  private

  def by_category(transactions)
    sums = transactions.where(type: "expense").group(:category_id).sum(:amount)
    categories = current_user.categories.where(id: sums.keys).index_by(&:id)

    sums.sort_by { |id, amount| [ -amount, id ] }.map do |id, amount|
      { categoryId: id, name: categories[id].name, color: categories[id].color, amount: amount.to_i }
    end
  end

  # 記録のない月も 0 円として並べる。全期間は最初の記録から最後の記録まで
  def by_month(transactions, range)
    sums = transactions.group(MONTH_OF_DATE, :type).sum(:amount)
    first = range.begin || transactions.minimum(:date)&.beginning_of_month
    last = range.end || transactions.maximum(:date)
    return [] unless first

    months = []
    day = first
    while day <= last
      month = day.strftime("%Y-%m")
      months << {
        month:,
        income: sums.fetch([ month, "income" ], 0).to_i,
        expense: sums.fetch([ month, "expense" ], 0).to_i
      }
      day = day.next_month
    end
    months
  end
end
