require "test_helper"

class ExpenseCollectionsFlowTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user_with_ledger(email: "collections@example.com", name: "Collections User")
    @ledger = @user.default_ledger

    sign_in_as(@user)
    assert_response :success
  end

  test "creates and updates collection notes" do
    post "/ledgers/#{@ledger.id}/expense_collections", params: {
      expense_collection: {
        name: "Weekend trip",
        notes: "Hotel, gas, and snacks"
      }
    }

    assert_response :created
    collection_id = response.parsed_body.dig("collection", "id")
    assert_equal "Hotel, gas, and snacks", response.parsed_body.dig("collection", "notes")

    patch "/ledgers/#{@ledger.id}/expense_collections/#{collection_id}", params: {
      expense_collection: {
        notes: "Hotel, gas, snacks, and museum tickets"
      }
    }

    assert_response :success
    assert_equal "Hotel, gas, snacks, and museum tickets", response.parsed_body.dig("collection", "notes")

    get "/ledgers/#{@ledger.id}/expense_collections/#{collection_id}"

    assert_response :success
    assert_equal "Hotel, gas, snacks, and museum tickets", response.parsed_body.dig("collection", "notes")
  end
end
