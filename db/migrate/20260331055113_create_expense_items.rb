class CreateExpenseItems < ActiveRecord::Migration[8.1]
  def change
    create_table :expense_items do |t|
      t.string :name, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.date :expense_date, null: false
      t.text :notes
      t.json :metadata, null: false, default: {}
      t.references :user, null: false, foreign_key: true
      t.references :expense_category, null: false, foreign_key: true
      t.references :expense_collection, foreign_key: true

      t.timestamps
    end

    add_index :expense_items, :expense_date
  end
end
