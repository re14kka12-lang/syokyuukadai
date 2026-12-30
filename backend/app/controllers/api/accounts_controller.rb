class Api::AccountsController < ApplicationController
  include AccountAuthentication

  before_action :set_account, only: %i[update destroy]

  def index
    accounts = current_user.accounts.includes(:entries).order(:id)
    render json: accounts.map { AccountSerializer.new(_1) }
  end

  def create
    save(current_user.accounts.new, :created)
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
    @account = current_user.accounts.find(params[:id])
  end

  def save(account, status)
    input = params.permit(:name, :openingBalance)
    account.assign_attributes(name: input[:name].to_s, opening_balance: input[:openingBalance])

    if account.save
      render json: AccountSerializer.new(account), status:
    else
      render_errors(account)
    end
  end
end
