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
      @current_user ||= User.active.find_by(id: session[:user_id])
    end

    def current_membership
      return @current_membership if defined?(@current_membership)
      return @current_membership = nil if current_user.blank?

      requested_ledger_id = params[:ledger_id].presence || (controller_name == "ledgers" ? params[:id].presence : nil)
      return @current_membership = current_user.default_membership unless requested_ledger_id

      @current_membership = current_user.active_ledger_memberships.find_by(ledger_id: requested_ledger_id)
    end

    def current_ledger
      @current_ledger ||= begin
        ledger = current_membership&.ledger
        ledger if ledger&.active?
      end
    end

    def require_current_ledger!
      return if current_ledger

      render_error("Ledger not found or inaccessible", :not_found)
    end

    def require_current_ledger_owner!
      return if current_membership&.role == LedgerMembership::ROLES.first

      render_error("Ledger owner access required", :forbidden)
    end

    def ledger_payload(ledger, membership: nil)
      membership ||= current_user&.active_ledger_memberships&.find_by(ledger_id: ledger.id)
      {
        id: ledger.id,
        name: ledger.name,
        status: ledger.status,
        owner_user_id: ledger.owner_user_id,
        role: membership&.role,
        is_default: membership&.is_default || false
      }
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
