require "json"
require "net/http"

module Auth
  class GoogleTokenVerifier
    class VerificationError < StandardError; end

    GOOGLE_TOKEN_INFO_URI = URI("https://oauth2.googleapis.com/tokeninfo").freeze

    def self.verify!(id_token)
      raise VerificationError, "Missing Google id_token" if id_token.blank?

      if (Rails.env.development? || Rails.env.test?) && id_token.start_with?("dev:")
        email = id_token.delete_prefix("dev:").presence || "demo@example.com"
        return {
          "sub" => "dev-#{email}",
          "email" => email,
          "name" => email.split("@").first.humanize,
          "picture" => nil
        }
      end

      uri = GOOGLE_TOKEN_INFO_URI.dup
      uri.query = URI.encode_www_form(id_token:)

      response = Net::HTTP.get_response(uri)
      raise VerificationError, "Google token verification failed" unless response.is_a?(Net::HTTPSuccess)

      payload = JSON.parse(response.body)
      email = payload["email"].to_s.downcase

      raise VerificationError, "Email missing from Google token" if email.blank?
      raise VerificationError, payload["error_description"] if payload["error_description"].present?

      payload.merge("email" => email)
    rescue JSON::ParserError, SocketError, Timeout::Error => error
      raise VerificationError, error.message
    end
  end
end
