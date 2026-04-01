require "test_helper"

class ExpenseItemTest < ActiveSupport::TestCase
  test "recalculates collection totals and dates after lifecycle changes" do
    user = create_user_with_ledger(email: "owner@example.com", name: "Owner", identifier: "owner-sub")
    ledger = user.default_ledger
    category = user.expense_categories.create!(name: "Travel", icon: "plane", ledger:)
    collection = user.expense_collections.create!(name: "Tokyo Trip", expense_category: category, ledger:)

    first_item = user.expense_items.create!(
      name: "Flight",
      amount: 120.50,
      expense_date: Date.new(2026, 3, 18),
      ledger:,
      expense_category: category,
      expense_collection: collection
    )

    collection.reload
    assert_equal BigDecimal("120.5"), collection.total
    assert_equal Date.new(2026, 3, 18), collection.start_date
    assert_equal Date.new(2026, 3, 18), collection.end_date

    second_item = user.expense_items.create!(
      name: "Hotel",
      amount: 300,
      expense_date: Date.new(2026, 3, 20),
      ledger:,
      expense_category: category,
      expense_collection: collection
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

  test "rejects item when collection category does not match" do
    user = create_user_with_ledger(email: "owner2@example.com", name: "Owner 2", identifier: "owner-sub-2")
    ledger = user.default_ledger
    food = user.expense_categories.create!(name: "Food", icon: "utensils", ledger:)
    travel = user.expense_categories.create!(name: "Travel", icon: "plane", ledger:)
    collection = user.expense_collections.create!(name: "Trip", expense_category: travel, ledger:)

    item = user.expense_items.new(
      name: "Lunch",
      amount: 25,
      expense_date: Date.new(2026, 3, 1),
      ledger:,
      expense_category: food,
      expense_collection: collection
    )

    assert_not item.valid?
    assert_includes item.errors[:expense_category], "must match the collection category"
  end
end
