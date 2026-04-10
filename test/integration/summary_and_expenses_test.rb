require "test_helper"

class SummaryAndExpensesTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_user_with_ledger(email: "demo@example.com", name: "Summary User")
    @ledger = @user.default_ledger
    @food = @user.expense_categories.create!(name: "Food", icon: "utensils", ledger: @ledger)
    @travel = @user.expense_categories.create!(name: "Travel", icon: "plane", ledger: @ledger)
    @collection = @user.expense_collections.create!(name: "Tokyo Trip", ledger: @ledger)

    @user.expense_items.create!(
      merchant: "Delta",
      amount: 320,
      expense_date: Date.new(2026, 3, 18),
      ledger: @ledger,
      expense_category: @travel,
      expense_collection: @collection,
      notes: "Flight"
    )
    @user.expense_items.create!(
      merchant: "Sushi Nakazawa",
      amount: 45.25,
      expense_date: Date.new(2026, 3, 19),
      ledger: @ledger,
      expense_category: @food,
      notes: "Sushi"
    )
    @user.expense_items.create!(
      merchant: "Blue Bottle",
      amount: 6.50,
      expense_date: Date.new(2026, 2, 28),
      ledger: @ledger,
      expense_category: @food,
      notes: "Coffee"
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
    get "/ledgers/#{@ledger.id}/expenses/combined_list", params: { sort: "date_desc" }

    assert_response :success
    collection_record = response.parsed_body["items"].find { |record| record["record_type"] == "collection" }
    assert_equal @user.id, collection_record.dig("user", "id")
    assert_nil collection_record.dig("user", "avatar_url")
    assert_equal @user.id, collection_record.dig("expense_items", 0, "user", "id")

    get "/ledgers/#{@ledger.id}/expenses/combined_list", params: { search: "sushi", sort: "date_desc" }

    assert_response :success
    assert_equal 1, response.parsed_body["items"].length
    assert_equal "item", response.parsed_body["items"].first["record_type"]
    assert_equal "Sushi Nakazawa", response.parsed_body["items"].first["title"]
    assert_equal "Sushi", response.parsed_body["items"].first["notes"]
    assert_equal @user.id, response.parsed_body["items"].first.dig("user", "id")
    assert_nil response.parsed_body["items"].first.dig("user", "avatar_url")
  end

  test "returns merchant suggestions for the selected category from recent history" do
    @user.expense_items.create!(
      merchant: "Costco",
      amount: 88,
      expense_date: Date.current - 10.days,
      ledger: @ledger,
      expense_category: @food,
      notes: "Groceries"
    )
    @user.expense_items.create!(
      merchant: "Cost Plus",
      amount: 21,
      expense_date: Date.current - 20.days,
      ledger: @ledger,
      expense_category: @food,
      notes: "Snacks"
    )
    @user.expense_items.create!(
      merchant: "Corner Shop",
      amount: 14,
      expense_date: Date.current - 100.days,
      ledger: @ledger,
      expense_category: @food,
      notes: "Old purchase"
    )

    get "/ledgers/#{@ledger.id}/expense_items/merchant_suggestions", params: {
      expense_category_id: @food.id,
      query: "Co"
    }

    assert_response :success
    assert_equal [ "Costco", "Cost Plus" ], response.parsed_body["merchants"].map { |entry| entry["merchant"] }
  end

  test "creates and updates an expense without a merchant" do
    post "/ledgers/#{@ledger.id}/expense_items", params: {
      expense_item: {
        merchant: "",
        amount: 18.75,
        expense_date: "2026-03-22",
        notes: "No merchant receipt",
        expense_category_id: @food.id
      }
    }

    assert_response :created
    created_id = response.parsed_body.dig("expense_item", "id")
    assert_equal "", response.parsed_body.dig("expense_item", "merchant")

    patch "/ledgers/#{@ledger.id}/expense_items/#{created_id}", params: {
      expense_item: {
        merchant: "",
        amount: 19.25,
        expense_date: "2026-03-23",
        notes: "Still no merchant",
        expense_category_id: @food.id
      }
    }

    assert_response :success
    assert_equal "", response.parsed_body.dig("expense_item", "merchant")

    record = @ledger.expense_items.find(created_id)
    assert_equal "", record.merchant
    assert_equal BigDecimal("19.25"), record.amount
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
