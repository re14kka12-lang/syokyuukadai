class Api::BalancesController < ApplicationController
  include QuietLogging

  before_action { response.headers["Cache-Control"] = "no-store" }

  def show
    render_balance(BalanceSetting.first)
  end

  def update
    input = params[:balance].to_s
    unless input.match?(/\A\d{1,9}\z/)
      errors = { balance: "残高は0以上999,999,999以下の整数で入力してください" }
      return render json: { errors: }, status: :bad_request
    end

    setting = BalanceSetting.first_or_initialize
    setting.current_balance = input.to_i
    setting.save!
    render_balance(setting)
  end

  private

  def render_balance(setting)
    render json: { configured: setting.present?, balance: setting&.current_balance }
  end
end
