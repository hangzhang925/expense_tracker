module Api
  class BaseController < ActionController::API
    include ActionController::Cookies
    include Rails.application.routes.url_helpers

    rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable_entity
    rescue_from ActionController::ParameterMissing, with: :render_unprocessable_entity

    before_action :authenticate_user!

    private

    def authenticate_user!
      return if current_user

      render_error("Authentication required", :unauthorized)
    end

    def current_user
      @current_user ||= User.find_by(id: session[:user_id])
    end

    def render_error(message, status, details = nil)
      payload = { error: { message:, status: Rack::Utils.status_code(status) } }
      payload[:error][:details] = details if details.present?
      render json: payload, status:
    end

    def render_unprocessable_entity(exception)
      message = exception.respond_to?(:record) ? exception.record.errors.full_messages.to_sentence : exception.message
      details = exception.respond_to?(:record) ? exception.record.errors.to_hash(true) : nil
      render_error(message, :unprocessable_content, details)
    end

    def render_not_found(exception)
      render_error(exception.message, :not_found)
    end
  end
end
