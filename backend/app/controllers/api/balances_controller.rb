class Api::BalancesController < ApplicationController
  def show
    render_balance(current_user.balance_setting)
  end

  def update
    input = params[:balance].to_s
    unless input.match?(/\A\d{1,9}\z/)
      return render_field_error(:balance, "残高は0以上999,999,999以下の整数で入力してください")
    end

    setting = current_user.balance_setting || BalanceSetting.new(user: current_user)
    setting.current_balance = input.to_i
    setting.save!
    render_balance(setting)
  end

  private

  def render_balance(setting)
    render json: { configured: setting.present?, balance: setting&.current_balance }
  end
end
