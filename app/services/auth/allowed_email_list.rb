module Auth
  class AllowedEmailList
    DEVELOPMENT_EMAILS = [ "dev-local@example.com", "demo@example.com" ].freeze

    def self.include?(email)
      allowed_emails.include?(email.to_s.strip.downcase)
    end

    def self.allowed_emails
      credential_emails = Array.wrap(Rails.application.credentials.dig(:whitelist, :emails))
      env_emails = ENV.fetch("ALLOWED_EMAILS", "").split(",")
      dev_emails = dev_login_enabled? ? DEVELOPMENT_EMAILS : []

      configured = (credential_emails + env_emails + dev_emails).filter_map do |value|
        normalized = value.to_s.strip.downcase
        normalized if normalized.present?
      end.uniq

      return configured if configured.any?
      return DEVELOPMENT_EMAILS if dev_login_enabled?

      []
    end

    def self.dev_login_enabled?
      ActiveModel::Type::Boolean.new.cast(ENV["ENABLE_DEV_LOGIN"])
    end
  end
end
