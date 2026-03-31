module Api
  class AuthController < BaseController
    skip_before_action :authenticate_user!, only: [ :google ]

    def google
      payload = Auth::GoogleTokenVerifier.verify!(params.require(:id_token))
      email = payload.fetch("email")

      unless Auth::AllowedEmailList.include?(email)
        return render_error("This account is not authorized", :forbidden)
      end

      user = User.find_or_initialize_by(google_sub: payload.fetch("sub"))
      user.update!(
        email:,
        name: payload["name"].presence || email,
        avatar_url: payload["picture"]
      )

      session[:user_id] = user.id
      render json: { user: user_payload(user) }
    rescue Auth::GoogleTokenVerifier::VerificationError => error
      render_error(error.message, :unauthorized)
    end

    def show
      render json: { user: user_payload(current_user) }
    end

    def logout
      reset_session
      head :no_content
    end

    private

    def user_payload(user)
      {
        id: user.id,
        email: user.email,
        name: user.name,
        avatar_url: user.avatar_url
      }
    end
  end
end
