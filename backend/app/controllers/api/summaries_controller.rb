class Api::SummariesController < ApplicationController
  include MonthParam

  def show
    first_day = month_start or return

    transactions = Transaction.in_month(first_day)
    totals = transactions.group(:type).sum(:amount)
    income = totals.fetch("income", 0).to_i
    expense = totals.fetch("expense", 0).to_i

    render json: { income:, expense:, balance: income - expense, expenseByCategory: by_category(transactions) }
  end

  private

  def by_category(transactions)
    sums = transactions.where(type: "expense").group(:category_id).sum(:amount)
    names = Category.where(id: sums.keys).pluck(:id, :name).to_h

    sums.sort_by { |id, amount| [ -amount, id ] }
      .map { |id, amount| { categoryId: id, name: names[id], amount: amount.to_i } }
  end
end
