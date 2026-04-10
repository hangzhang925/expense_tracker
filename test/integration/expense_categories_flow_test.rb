require "test_helper"

class ExpenseCategoriesFlowTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user_with_ledger(email: "category-flow@example.com", name: "Category Flow")
    @ledger = @user.default_ledger
    @category = @user.expense_categories.create!(name: "Parking", icon: "car", ledger: @ledger, scope_kind: ExpenseCategory::SCOPE_CUSTOM)

    sign_in_as(@user)
    assert_response :success
  end

  test "rejects duplicate category names case-insensitively" do
    post "/ledgers/#{@ledger.id}/expense_categories", params: {
      expense_category: {
        name: " parking ",
        icon: "🧾"
      }
    }

    assert_response :unprocessable_content
    assert_match(/already been taken/i, response.parsed_body.dig("error", "message"))
  end

  test "updates only the icon for a custom category" do
    patch "/ledgers/#{@ledger.id}/expense_categories/#{@category.id}", params: {
      expense_category: {
        name: "Should not change",
        icon: "🚗"
      }
    }

    assert_response :success
    assert_equal "Parking", response.parsed_body.dig("category", "name")
    assert_equal "🚗", response.parsed_body.dig("category", "icon")
    assert_equal "Parking", @category.reload.name
    assert_equal "🚗", @category.icon
  end

  test "rejects multi-character category icons" do
    post "/ledgers/#{@ledger.id}/expense_categories", params: {
      expense_category: {
        name: "Transit",
        icon: "ab"
      }
    }

    assert_response :unprocessable_content
    assert_match(/single symbol/i, response.parsed_body.dig("error", "message"))
  end
end
