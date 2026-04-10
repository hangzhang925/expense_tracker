class AddExpenseCollectionToExpenseEntryDrafts < ActiveRecord::Migration[8.1]
  def change
    add_reference :expense_entry_drafts, :expense_collection, foreign_key: true
  end
end
