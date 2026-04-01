module Api
  class AuthController < BaseController
    skip_before_action :authenticate_user!, only: [ :google ]

    def google
      payload = Auth::GoogleTokenVerifier.verify!(params.require(:id_token))
      email = payload.fetch("email")

      unless Auth::AllowedEmailList.include?(email)
        return render_error("This account is not authorized", :forbidden)
      end

      user = User.find_or_initialize_by(login_type: "google", identifier: payload.fetch("sub"))
      user.update!(
        email:,
        name: payload["name"].presence || email,
        avatar_url: payload["picture"],
        status: "active"
      )

      ensure_personal_ledger!(user)

      session[:user_id] = user.id
      render json: auth_payload(user)
    rescue Auth::GoogleTokenVerifier::VerificationError => error
      render_error(error.message, :unauthorized)
    end

    def show
      render json: auth_payload(current_user)
    end

    def logout
      reset_session
      head :no_content
    end

    private

    def ensure_personal_ledger!(user)
      return if user.ledger_memberships.active.exists?

      ledger = Ledger.create!(
        name: user.name.presence || user.email,
        owner_user: user,
        status: "active"
      )

      LedgerMembership.create!(
        ledger:,
        user:,
        role: "owner",
        status: "active",
        is_default: true
      )
    end

    def auth_payload(user)
      memberships = user.active_ledger_memberships.default_first
      {
        user: user_payload(user),
        ledgers: memberships.map { |membership| ledger_payload(membership) },
        default_ledger_id: user.default_ledger&.id
      }
    end

    def user_payload(user)
      {
        id: user.id,
        email: user.email,
        name: user.name,
        avatar_url: user.avatar_url
      }
    end

    def ledger_payload(membership)
      {
        id: membership.ledger.id,
        name: membership.ledger.name,
        role: membership.role,
        is_default: membership.is_default
      }
    end
  end
end
