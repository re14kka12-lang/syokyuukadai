class Api::AccountEntriesController < ApplicationController
  include AccountAuthentication

  before_action :set_account

  def create
    save(@account.entries.new, :created)
  end

  def update
    save(@account.entries.find(params[:id]), :ok)
  end

  def destroy
    @account.entries.find(params[:id]).destroy!
    head :no_content
  end

  private

  def set_account
    @account = current_user.accounts.find(params[:account_id])
  end

  def save(entry, status)
    input = params.permit(:date, :direction, :amount, :memo)
    entry.assign_attributes(
      date: input[:date], direction: input[:direction], amount: input[:amount], memo: input[:memo]
    )

    if entry.save
      render json: AccountEntrySerializer.new(entry), status:
    else
      render_errors(entry)
    end
  end
end
