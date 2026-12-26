class ApplicationController < ActionController::API
  before_action :require_json, if: -> { request.post? || request.put? }

  rescue_from ActiveRecord::RecordNotFound do
    render json: { message: "データが見つかりません" }, status: :not_found
  end

  rescue_from ActionDispatch::Http::Parameters::ParseError do
    render json: { message: "送られた内容を読み取れません" }, status: :bad_request
  end

  private

  # ほかのサイトのフォームから書き込まれないように、JSON だけを受け付ける
  def require_json
    return if request.media_type == "application/json"

    render json: { message: "JSON で送ってください" }, status: :unsupported_media_type
  end

  # errors のキーは、画面の項目名(categoryId など)にそろえる
  def render_errors(record)
    errors = record.errors.group_by_attribute.to_h do |attribute, list|
      [ attribute.to_s.camelize(:lower), list.first.message ]
    end
    render json: { errors: }, status: :bad_request
  end
end
