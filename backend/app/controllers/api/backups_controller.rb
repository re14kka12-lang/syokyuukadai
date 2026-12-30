# 書き出しには口座の内容も含むため、パスワードと(設定していれば)パスコードを確認する
class Api::BackupsController < ApplicationController
  rate_limit to: 10, within: 3.minutes, with: -> { too_many_requests }

  before_action :confirm_secrets

  def export
    render json: Backup.new(current_user).export
  end

  def restore
    # 項目を絞り込まずに受け取る。内容は Backup が1件ずつ確認する
    data = request.request_parameters["backup"]
    Backup.new(current_user).restore!(data)
    head :no_content
  rescue Backup::Invalid
    render_field_error(:backup, "バックアップの内容が正しくありません。記録は変更していません")
  end

  private

  def confirm_secrets
    return unless confirm_password(params[:currentPassword])

    lock = current_user.app_lock
    return if lock.nil? || lock.verify_passcode(params[:passcode])

    message = lock.locked_out? ? "失敗が続いたため、5分後にやり直してください" : "パスコードが違います"
    render_field_error(:passcode, message)
  end
end
