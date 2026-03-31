require "test_helper"

class SummaryAndExpensesTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "demo@example.com", name: "Summary User", google_sub: "dev-demo@example.com")
    @food = @user.expense_categories.create!(name: "Food", icon: "utensils")
    @travel = @user.expense_categories.create!(name: "Travel", icon: "plane")
    @collection = @user.expense_collections.create!(name: "Tokyo Trip", expense_category: @travel)

    @user.expense_items.create!(
      name: "Flight",
      amount: 320,
      expense_date: Date.new(2026, 3, 18),
      expense_category: @travel,
      expense_collection: @collection
    )
    @user.expense_items.create!(
      name: "Sushi",
      amount: 45.25,
      expense_date: Date.new(2026, 3, 19),
      expense_category: @food
    )
    @user.expense_items.create!(
      name: "Coffee",
      amount: 6.50,
      expense_date: Date.new(2026, 2, 28),
      expense_category: @food
    )

    sign_in_as(@user)
    assert_response :success
  end

  test "returns monthly summary grouped by category" do
    get "/summary/monthly", params: { month: "2026-03" }

    assert_response :success
    assert_equal "365.25", response.parsed_body["total"]
    assert_equal 2, response.parsed_body["categories"].length
    assert_equal "Travel", response.parsed_body["categories"].first["name"]
  end

  test "returns combined list with collections and standalone items" do
    get "/expenses/combined_list", params: { search: "to", sort: "date_desc" }

    assert_response :success
    assert_equal 1, response.parsed_body["items"].length
    assert_equal "collection", response.parsed_body["items"].first["record_type"]
    assert_equal "Tokyo Trip", response.parsed_body["items"].first["title"]
  end
end
