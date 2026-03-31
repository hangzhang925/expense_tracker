module Auth
  class AllowedEmailList
    def self.include?(email)
      allowed_emails.include?(email.to_s.strip.downcase)
    end

    def self.allowed_emails
      credential_emails = Array.wrap(Rails.application.credentials.dig(:whitelist, :emails))
      env_emails = ENV.fetch("ALLOWED_EMAILS", "").split(",")

      configured = (credential_emails + env_emails).filter_map do |value|
        normalized = value.to_s.strip.downcase
        normalized if normalized.present?
      end.uniq

      return configured if configured.any?
      return [ "demo@example.com" ] if Rails.env.development? || Rails.env.test?

      []
    end
  end
end
