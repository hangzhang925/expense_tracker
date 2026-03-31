class CreateExpenseCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :expense_categories do |t|
      t.string :name, null: false
      t.string :icon, null: false
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end

    add_index :expense_categories, [ :user_id, :name ], unique: true
  end
end
