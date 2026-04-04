require "test_helper"

class ExpenseCollectionTest < ActiveSupport::TestCase
  test "allows collections without a category" do
    user = create_user_with_ledger(email: "collection@example.com", name: "Collection Owner", identifier: "collection-owner")
    ledger = user.default_ledger

    collection = user.expense_collections.new(name: "Weekend trip", ledger:)

    assert collection.valid?
  end
end
