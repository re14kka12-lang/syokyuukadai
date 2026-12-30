class Api::TransactionsController < ApplicationController
  include PeriodParam

  before_action :set_transaction, only: %i[show update destroy]

  def index
    range = date_range or return

    transactions = current_user.transactions.in_range(range).includes(:category)
      .order(date: :desc, created_at: :desc, id: :desc)
    transactions = transactions.where(category_id: params[:categoryId]) if params[:categoryId].present?
    if params[:q].present?
      pattern = "%#{Transaction.sanitize_sql_like(params[:q].to_s)}%"
      transactions = transactions.where(Transaction.arel_table[:memo].matches(pattern, nil, true))
    end

    # limit を指定すると、新しい順に先頭だけを返す(指定がなければ、すべて)
    if params[:limit].present?
      unless params[:limit].to_s.match?(/\A[1-9]\d{0,4}\z/)
        return render json: { message: "limit は1〜99999で指定してください" }, status: :bad_request
      end

      transactions = transactions.limit(params[:limit].to_i)
    end

    render json: transactions.map { TransactionSerializer.new(_1) }
  end

  def show
    render json: TransactionSerializer.new(@transaction)
  end

  def create
    save(current_user.transactions.new, :created)
  end

  def update
    save(@transaction, :ok)
  end

  def destroy
    @transaction.destroy!
    head :no_content
  end

  private

  def set_transaction
    @transaction = current_user.transactions.find(params[:id])
  end

  def save(transaction, status)
    input = params.permit(:date, :type, :amount, :categoryId, :memo)
    transaction.assign_attributes(
      date: input[:date], type: input[:type], amount: input[:amount],
      category_id: input[:categoryId], memo: input[:memo]
    )

    if transaction.save
      render json: TransactionSerializer.new(transaction), status:
    else
      render_errors(transaction)
    end
  end
end
