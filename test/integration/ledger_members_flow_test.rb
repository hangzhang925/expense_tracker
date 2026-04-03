require "test_helper"

class LedgerMembersFlowTest < ActionDispatch::IntegrationTest
  test "owner can lookup and invite an existing active user by email" do
    owner = create_user_with_ledger(email: "qa-owner@example.com", name: "QA Owner", identifier: "qa-owner-sub")
    member = create_user_with_ledger(email: "qa-member@example.com", name: "QA Member", identifier: "qa-member-sub")

    sign_in_as(owner)
    assert_response :success

    get "/users/lookup", params: { email: member.email }
    assert_response :success
    assert_equal member.email, response.parsed_body.dig("user", "email")

    post "/ledgers/#{owner.default_ledger.id}/members", params: { member: { email: member.email } }, as: :json
    assert_response :created
    assert_equal member.email, response.parsed_body.dig("member", "email")

    membership = owner.default_ledger.all_ledger_memberships.active.find_by(user_id: member.id)
    assert membership.present?
    assert_equal "member", membership.role
  end
end
