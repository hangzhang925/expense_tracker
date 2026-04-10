class AddMerchantToExpenseItems < ActiveRecord::Migration[8.1]
  def change
    add_column :expense_items, :merchant, :string
    add_index :expense_items, [ :ledger_id, :merchant ]
  end
end
