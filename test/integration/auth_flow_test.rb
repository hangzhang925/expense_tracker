require "test_helper"

class AuthFlowTest < ActionDispatch::IntegrationTest
  test "signs in whitelisted Google user and returns session user" do
    with_allowed_emails("demo@example.com") do
      post "/auth/google", params: { id_token: "dev:demo@example.com" }
    end

    assert_response :success
    assert_equal "demo@example.com", response.parsed_body.dig("user", "email")
    assert_equal [], response.parsed_body.fetch("ledgers")
    assert_nil response.parsed_body["default_ledger_id"]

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

  test "reuses existing whitelisted user when google identifier changes" do
    existing_user = User.create!(
      email: "yuanqiliu0416@gmail.com",
      name: "Yuan Qi Liu",
      login_type: "google",
      identifier: "legacy-google-sub",
      status: "active"
    )

    with_allowed_emails("yuanqiliu0416@gmail.com") do
      post "/auth/google", params: { id_token: "dev:yuanqiliu0416@gmail.com" }
    end

    assert_response :success
    assert_equal existing_user.id, response.parsed_body.dig("user", "id")

    existing_user.reload
    assert_equal "dev-yuanqiliu0416@gmail.com", existing_user.identifier
    assert_equal "yuanqiliu0416@gmail.com", existing_user.email
    assert_equal "active", existing_user.status
    assert_equal 1, User.where(email: "yuanqiliu0416@gmail.com").count
  end
end
