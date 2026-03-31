class CreateExpenseCollections < ActiveRecord::Migration[8.1]
  def change
    create_table :expense_collections do |t|
      t.string :name, null: false
      t.date :start_date
      t.date :end_date
      t.decimal :total, precision: 12, scale: 2, null: false, default: 0
      t.references :user, null: false, foreign_key: true
      t.references :expense_category, null: false, foreign_key: true

      t.timestamps
    end

    add_index :expense_collections, :start_date
    add_index :expense_collections, :end_date
  end
end
