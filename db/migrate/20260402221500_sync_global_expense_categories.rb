class SyncGlobalExpenseCategories < ActiveRecord::Migration[8.1]
  TARGET_CATEGORIES = [
    { aliases: [ "Dining", "餐饮" ], name: "Dining", icon: "🍽️" },
    { aliases: [ "Pets", "宠物" ], name: "Pets", icon: "🐾" },
    { aliases: [ "Travel", "旅行" ], name: "Travel", icon: "✈️" },
    { aliases: [ "Household", "生活用品", "日用" ], name: "Household", icon: "🧴" },
    { aliases: [ "Medical", "医疗" ], name: "Medical", icon: "💊" },
    { aliases: [ "Fuel", "加油" ], name: "Fuel", icon: "⛽" },
    { aliases: [ "Entertainment", "娱乐" ], name: "Entertainment", icon: "🎮" },
    { aliases: [ "Childcare", "孩子开销", "育儿" ], name: "Childcare", icon: "🍼" },
    { aliases: [ "Gifts", "礼品", "人情" ], name: "Gifts", icon: "🎁" },
  ].freeze

  class MigrationExpenseCategory < ApplicationRecord
    self.table_name = "expense_categories"
  end

  def up
    MigrationExpenseCategory.reset_column_information
    now = Time.current
    keep_ids = []

    TARGET_CATEGORIES.each do |target|
      category = MigrationExpenseCategory.where(scope_kind: "global", name: target[:aliases]).order(:id).first

      if category
        category.update_columns(
          name: target[:name],
          icon: target[:icon],
          status: "active",
          updated_at: now
        )
      else
        category = MigrationExpenseCategory.create!(
          name: target[:name],
          icon: target[:icon],
          scope_kind: "global",
          status: "active",
          created_at: now,
          updated_at: now
        )
      end

      keep_ids << category.id
    end

    MigrationExpenseCategory.where(scope_kind: "global").where.not(id: keep_ids).update_all(status: "deleted", updated_at: now)
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
