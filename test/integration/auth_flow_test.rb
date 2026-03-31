require "test_helper"

class AuthFlowTest < ActionDispatch::IntegrationTest
  test "signs in whitelisted Google user and returns session user" do
    with_allowed_emails("demo@example.com") do
      post "/auth/google", params: { id_token: "dev:demo@example.com" }
    end

    assert_response :success
    assert_equal "demo@example.com", response.parsed_body.dig("user", "email")

    get "/auth/session"
    assert_response :success
    assert_equal "Demo", response.parsed_body.dig("user", "name")
  end

  test "rejects non whitelisted user" do
    with_allowed_emails("demo@example.com") do
      post "/auth/google", params: { id_token: "dev:blocked@example.com" }
    end

    assert_response :forbidden
    assert_equal "This account is not authorized", response.parsed_body.dig("error", "message")
  end
end
