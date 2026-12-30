# 失敗が続いたら、しばらく受け付けない(failed_attempts と locked_until の列を使う)
module Lockable
  extend ActiveSupport::Concern

  MAX_ATTEMPTS = 5
  LOCK_TIME = 5.minutes

  def locked_out?
    locked_until.present? && locked_until.future?
  end

  # ブロックが true を返せば成功。受け付けない間は、正しくても false
  def attempt
    with_lock do
      next false if locked_out?

      if yield
        update_columns(failed_attempts: 0, locked_until: nil)
        true
      else
        attempts = failed_attempts + 1
        over = attempts >= MAX_ATTEMPTS
        update_columns(failed_attempts: over ? 0 : attempts, locked_until: over ? LOCK_TIME.from_now : nil)
        false
      end
    end
  end
end
