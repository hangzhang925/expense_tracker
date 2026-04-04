module Api
  class AuthController < BaseController
    skip_before_action :authenticate_user!, only: [ :google ]

    def google
      payload = Auth::GoogleTokenVerifier.verify!(params.require(:id_token))
      email = payload.fetch("email")

      unless Auth::AllowedEmailList.include?(email)
        return render_error("This account is not authorized", :forbidden)
      end

      user = find_or_initialize_google_user(payload)
      user.update!(
        identifier: payload.fetch("sub"),
        email:,
        name: payload["name"].presence || email,
        avatar_url: payload["picture"],
        status: "active"
      )

      session[:user_id] = user.id
      render json: auth_payload(user)
    rescue Auth::GoogleTokenVerifier::VerificationError => error
      render_error(error.message, :unauthorized)
    end

    def show
      render json: auth_payload(current_user)
    end

    def update
      current_user.assign_attributes(profile_params)
      current_user.avatar.attach(profile_params[:avatar]) if profile_params[:avatar].present?
      current_user.save!

      render json: auth_payload(current_user)
    end

    def logout
      reset_session
      head :no_content
    end

    private

    def auth_payload(user)
      memberships = user.active_ledger_memberships.default_first
      {
        user: user_payload(user, include_email: true),
        ledgers: memberships.map do |membership|
          ledger_payload(membership.ledger, membership:)
        end,
        default_ledger_id: user.default_ledger&.id
      }
    end

    def find_or_initialize_google_user(payload)
      identifier = payload.fetch("sub")
      email = payload.fetch("email")

      User.find_by(login_type: "google", identifier: identifier) ||
        User.find_by(login_type: "google", email: email) ||
        User.new(login_type: "google", identifier: identifier)
    end

    def profile_params
      if params[:profile].present?
        params.require(:profile).permit(:name, :avatar)
      else
        params.permit(:name, :avatar)
      end
    end
  end
end
