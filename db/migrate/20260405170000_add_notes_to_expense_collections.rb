class AddNotesToExpenseCollections < ActiveRecord::Migration[8.1]
  def change
    add_column :expense_collections, :notes, :text
  end
end
