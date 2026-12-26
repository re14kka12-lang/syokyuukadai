# クエリの month=YYYY-MM を、その月の1日に変換する
module MonthParam
  extend ActiveSupport::Concern

  private

  def month_start
    match = params[:month].to_s.match(/\A(\d{4})-(0[1-9]|1[0-2])\z/)
    return Date.new(match[1].to_i, match[2].to_i, 1) if match

    render json: { message: "月は YYYY-MM の形で指定してください" }, status: :bad_request
    nil
  end
end
