require "test_helper"

class ExpenseItemTest < ActiveSupport::TestCase
  test "recalculates collection totals and dates after lifecycle changes" do
    user = create_user_with_ledger(email: "owner@example.com", name: "Owner", identifier: "owner-sub")
    ledger = user.default_ledger
    category = user.expense_categories.create!(name: "Travel", icon: "plane", ledger:)
    collection = user.expense_collections.create!(name: "Tokyo Trip", ledger:)

    first_item = user.expense_items.create!(
      merchant: "Flight Center",
      amount: 120.50,
      expense_date: Date.new(2026, 3, 18),
      ledger:,
      expense_category: category,
      expense_collection: collection,
      notes: "Flight"
    )

    collection.reload
    assert_equal BigDecimal("120.5"), collection.total
    assert_equal Date.new(2026, 3, 18), collection.start_date
    assert_equal Date.new(2026, 3, 18), collection.end_date

    second_item = user.expense_items.create!(
      merchant: "Hilton",
      amount: 300,
      expense_date: Date.new(2026, 3, 20),
      ledger:,
      expense_category: category,
      expense_collection: collection,
      notes: "Hotel"
    )

    collection.reload
    assert_equal BigDecimal("420.5"), collection.total
    assert_equal Date.new(2026, 3, 18), collection.start_date
    assert_equal Date.new(2026, 3, 20), collection.end_date

    first_item.soft_delete!

    collection.reload
    assert_equal BigDecimal("300.0"), collection.total
    assert_equal Date.new(2026, 3, 20), collection.start_date
    assert_equal Date.new(2026, 3, 20), collection.end_date

    second_item.update!(expense_collection: nil)

    collection.reload
    assert_equal BigDecimal("0.0"), collection.total
    assert_nil collection.start_date
    assert_nil collection.end_date
  end

  test "accepts global categories on a ledger expense" do
    user = create_user_with_ledger(email: "owner2@example.com", name: "Owner 2", identifier: "owner-sub-2")
    ledger = user.default_ledger
    global = ExpenseCategory.create!(name: "餐饮-测试", icon: "🍜", scope_kind: ExpenseCategory::SCOPE_GLOBAL, status: "active")

    item = user.expense_items.new(
      merchant: "Lunch Place",
      amount: 25,
      expense_date: Date.new(2026, 3, 1),
      ledger:,
      expense_category: global
    )

    assert item.valid?
  end

  test "allows merchant to be blank" do
    user = create_user_with_ledger(email: "owner3@example.com", name: "Owner 3", identifier: "owner-sub-3")
    ledger = user.default_ledger
    category = user.expense_categories.create!(name: "Food", icon: "utensils", ledger:)

    item = user.expense_items.new(
      amount: 10,
      expense_date: Date.new(2026, 3, 1),
      ledger:,
      expense_category: category
    )

    assert item.valid?
  end
end
