# date 列の確認。実在する日付で、決めた範囲に入っていること
module Dated
  extend ActiveSupport::Concern

  # 画面の範囲(frontend/src/lib/validate.ts)とそろえる
  DATE_RANGE = Date.new(1900, 1, 1)..Date.new(2100, 12, 31)

  included do
    validate :date_must_exist
  end

  private

  # "2026-02-30" のような実在しない日付は nil になる
  def date_must_exist
    unless date && date_before_type_cast.to_s.match?(/\A\d{4}-\d{2}-\d{2}\z/)
      return errors.add(:date, "日付を入力してください")
    end

    errors.add(:date, "日付は1900年から2100年までで入力してください") unless DATE_RANGE.cover?(date)
  end
end
