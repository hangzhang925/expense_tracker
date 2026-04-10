class RemoveNameFromExpenseItems < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE expense_items
      SET merchant = name
      WHERE (merchant IS NULL OR TRIM(merchant) = '')
        AND name IS NOT NULL
        AND TRIM(name) <> ''
    SQL

    execute <<~SQL
      UPDATE expense_items
      SET notes = name
      WHERE name IS NOT NULL
        AND TRIM(name) <> ''
    SQL

    remove_column :expense_items, :name, :string
  end

  def down
    add_column :expense_items, :name, :string

    execute <<~SQL
      UPDATE expense_items
      SET name = COALESCE(NULLIF(TRIM(merchant), ''), NULLIF(TRIM(notes), ''))
    SQL

    change_column_null :expense_items, :name, false
  end
end
