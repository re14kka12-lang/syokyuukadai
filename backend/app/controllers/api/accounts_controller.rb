class Api::AccountsController < ApplicationController
  include AccountAuthentication

  before_action :set_account, only: %i[update destroy]

  def index
    render json: Account.includes(:entries).order(:id)
  end

  def create
    save(Account.new, :created)
  end

  def update
    save(@account, :ok)
  end

  def destroy
    @account.destroy!
    head :no_content
  end

  private

  def set_account
    @account = Account.find(params[:id])
  end

  def save(account, status)
    input = params.permit(:name, :openingBalance)
    account.assign_attributes(name: input[:name].to_s, opening_balance: input[:openingBalance])

    if account.save
      render json: account, status:
    else
      render_errors(account)
    end
  end
end
