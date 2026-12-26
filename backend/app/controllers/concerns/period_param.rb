# クエリの month=YYYY-MM と period から、集計する日付の範囲を決める
# period は、month を最後の月とする月数(1, 6, 12)か all(全期間)
module PeriodParam
  extend ActiveSupport::Concern

  MONTHS = %w[1 6 12].freeze

  private

  # 不正な指定のときは 400 を返して nil。全期間は範囲の指定なし(nil..nil)
  def date_range
    period = params[:period].presence || "1"
    return nil..nil if period == "all"

    match = params[:month].to_s.match(/\A(\d{4})-(0[1-9]|1[0-2])\z/)
    if match && MONTHS.include?(period)
      last_month = Date.new(match[1].to_i, match[2].to_i, 1)
      return (last_month << (period.to_i - 1))..last_month.end_of_month
    end

    render json: { message: "月は YYYY-MM、期間は 1、6、12、all で指定してください" }, status: :bad_request
    nil
  end
end
