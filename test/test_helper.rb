ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    parallelize(workers: 1)
  end
end

module AuthenticationTestHelper
  def create_user_with_ledger(email:, name:, identifier: nil)
    user = User.create!(
      email:,
      name:,
      login_type: "google",
      identifier: identifier || "dev-#{email}",
      status: "active"
    )
    user.ensure_personal_ledger!
    user.ensure_default_membership!
    user
  end

  def with_allowed_emails(*emails)
    original_allowed_emails = ENV["ALLOWED_EMAILS"]
    ENV["ALLOWED_EMAILS"] = emails.join(",")
    yield
  ensure
    ENV["ALLOWED_EMAILS"] = original_allowed_emails
  end

  def sign_in_as(user)
    with_allowed_emails(user.email) do
      post "/auth/google", params: { id_token: "dev:#{user.email}" }
    end
  end
end

class ActionDispatch::IntegrationTest
  include AuthenticationTestHelper
end

class ActiveSupport::TestCase
  include AuthenticationTestHelper
end
