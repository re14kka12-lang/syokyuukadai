# SQL には口座名や金額がそのまま書かれるため、この処理の間はログに残さない
module QuietLogging
  extend ActiveSupport::Concern

  included do
    around_action :without_sql_log
  end

  private

  def without_sql_log(&)
    ActiveRecord::Base.logger.silence(&)
  end
end
