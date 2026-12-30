class Api::MeController < ApplicationController
  rate_limit to: 10, within: 3.minutes, except: :show, with: -> { too_many_requests }

  def show
    render json: { email: current_user.email }
  end

  def password
    return unless confirm_password(params[:currentPassword])

    user = current_user
    user.password = params[:password].to_s
    return render_errors(user) unless user.save

    # ほかの端末はログアウトする
    user.sessions.where.not(id: current_session.id).delete_all
    head :no_content
  end

  def recovery_code
    return unless confirm_password(params[:currentPassword])

    code = current_user.issue_recovery_code
    current_user.save!
    render json: { recoveryCode: code }
  end
end
