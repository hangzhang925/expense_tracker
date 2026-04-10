require "test_helper"

class ExpenseCategoryTest < ActiveSupport::TestCase
  test "supports global categories without ledger or user" do
    category = ExpenseCategory.new(name: "Global Category Test", icon: "gift", scope_kind: ExpenseCategory::SCOPE_GLOBAL, status: "active")

    assert category.valid?
  end

  test "custom categories remain scoped to a ledger" do
    user = create_user_with_ledger(email: "categories@example.com", name: "Category Owner", identifier: "categories-owner")
    ledger = user.default_ledger

    user.expense_categories.create!(name: "Taxi", icon: "car", ledger:, scope_kind: ExpenseCategory::SCOPE_CUSTOM)
    duplicate = user.expense_categories.new(name: " taxi ", icon: "car", ledger:, scope_kind: ExpenseCategory::SCOPE_CUSTOM)

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:name], "has already been taken"
  end
end
