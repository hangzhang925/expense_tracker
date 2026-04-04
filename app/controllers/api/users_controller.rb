module Api
  class UsersController < BaseController
    def lookup
      email = params.require(:email).to_s.strip.downcase
      user = User.active.find_by(email:)

      if user
        render json: { user: user_payload(user, include_email: true) }
      else
        render_error("User not found", :not_found)
      end
    end
  end
end
