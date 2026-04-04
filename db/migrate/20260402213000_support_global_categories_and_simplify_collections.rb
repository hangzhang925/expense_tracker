class SupportGlobalCategoriesAndSimplifyCollections < ActiveRecord::Migration[8.1]
  GLOBAL_CATEGORIES = [
    [ "Dining", "🍽️" ],
    [ "Pets", "🐾" ],
    [ "Travel", "✈️" ],
    [ "Household", "🧴" ],
    [ "Medical", "💊" ],
    [ "Fuel", "⛽" ],
    [ "Entertainment", "🎮" ],
    [ "Childcare", "🍼" ],
    [ "Gifts", "🎁" ],
  ].freeze

  class MigrationExpenseCategory < ApplicationRecord
    self.table_name = "expense_categories"
  end

  def up
    add_column :expense_categories, :scope_kind, :string, null: false, default: "custom"

    change_column_null :expense_categories, :ledger_id, true
    change_column_null :expense_categories, :user_id, true
    change_column_null :expense_collections, :expense_category_id, true

    add_index :expense_categories, [ :scope_kind, :name ], name: "index_expense_categories_on_scope_kind_and_name"
    add_index :expense_categories, [ :ledger_id, :scope_kind, :name ], name: "index_expense_categories_on_ledger_scope_name"

    seed_global_categories
  end

  def down
    remove_index :expense_categories, name: "index_expense_categories_on_ledger_scope_name"
    remove_index :expense_categories, name: "index_expense_categories_on_scope_kind_and_name"

    MigrationExpenseCategory.where(scope_kind: "global").delete_all

    change_column_null :expense_collections, :expense_category_id, false
    change_column_null :expense_categories, :user_id, false
    change_column_null :expense_categories, :ledger_id, false

    remove_column :expense_categories, :scope_kind
  end

  private

  def seed_global_categories
    MigrationExpenseCategory.reset_column_information
    now = Time.current

    GLOBAL_CATEGORIES.each do |name, icon|
      next if MigrationExpenseCategory.exists?(name:, scope_kind: "global")

      MigrationExpenseCategory.create!(
        name:,
        icon:,
        scope_kind: "global",
        status: "active",
        created_at: now,
        updated_at: now
      )
    end
  end
end
