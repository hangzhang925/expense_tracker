require "test_helper"

class SummaryAndExpensesTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user_with_ledger(email: "demo@example.com", name: "Summary User")
    @ledger = @user.default_ledger
    @food = @user.expense_categories.create!(name: "Food", icon: "utensils", ledger: @ledger)
    @travel = @user.expense_categories.create!(name: "Travel", icon: "plane", ledger: @ledger)
    @collection = @user.expense_collections.create!(name: "Tokyo Trip", ledger: @ledger)

    @user.expense_items.create!(
      name: "Flight",
      amount: 320,
      expense_date: Date.new(2026, 3, 18),
      ledger: @ledger,
      expense_category: @travel,
      expense_collection: @collection
    )
    @user.expense_items.create!(
      name: "Sushi",
      amount: 45.25,
      expense_date: Date.new(2026, 3, 19),
      ledger: @ledger,
      expense_category: @food
    )
    @user.expense_items.create!(
      name: "Coffee",
      amount: 6.50,
      expense_date: Date.new(2026, 2, 28),
      ledger: @ledger,
      expense_category: @food
    )

    sign_in_as(@user)
    assert_response :success
  end

  test "returns monthly summary grouped by category" do
    get "/ledgers/#{@ledger.id}/summary/monthly", params: { month: "2026-03" }

    assert_response :success
    assert_equal "365.25", response.parsed_body["total"]
    assert_equal @ledger.id, response.parsed_body["ledger_id"]
    assert_equal 2, response.parsed_body["categories"].length
    assert_equal "Travel", response.parsed_body["categories"].first["name"]
  end

  test "returns combined list with collections and standalone items" do
    get "/ledgers/#{@ledger.id}/expenses/combined_list", params: { search: "to", sort: "date_desc" }

    assert_response :success
    assert_equal 1, response.parsed_body["items"].length
    assert_equal "collection", response.parsed_body["items"].first["record_type"]
    assert_equal "Tokyo Trip", response.parsed_body["items"].first["title"]
  end

  test "returns analytics summary overview for a selected month" do
    get "/ledgers/#{@ledger.id}/analytics/summary_overview", params: { period_type: "month", anchor_month: "2026-03" }

    assert_response :success
    assert_equal "March 2026", response.parsed_body.dig("period", "label")
    assert_equal "365.25", response.parsed_body.dig("totals", "expense")
  end

  test "returns analytics spending trend and category breakdown" do
    get "/ledgers/#{@ledger.id}/analytics/spending_trend", params: { anchor_month: "2026-03", months: 6, compare: "last_month" }

    assert_response :success
    assert_equal "month", response.parsed_body["granularity"]
    assert_equal 2, response.parsed_body["series"].length

    get "/ledgers/#{@ledger.id}/analytics/category_breakdown", params: { period_type: "month", anchor_month: "2026-03" }

    assert_response :success
    assert_equal "365.25", response.parsed_body["total"]
    assert_equal 2, response.parsed_body["categories"].length
  end
end
