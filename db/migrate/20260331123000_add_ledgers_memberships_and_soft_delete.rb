class AddLedgersMembershipsAndSoftDelete < ActiveRecord::Migration[8.1]
  class MigrationUser < ActiveRecord::Base
    self.table_name = "users"
  end

  class MigrationLedger < ActiveRecord::Base
    self.table_name = "ledgers"
  end

  class MigrationLedgerMembership < ActiveRecord::Base
    self.table_name = "ledger_memberships"
  end

  class MigrationExpenseCategory < ActiveRecord::Base
    self.table_name = "expense_categories"
  end

  class MigrationExpenseCollection < ActiveRecord::Base
    self.table_name = "expense_collections"
  end

  class MigrationExpenseItem < ActiveRecord::Base
    self.table_name = "expense_items"
  end

  def up
    rename_column :users, :google_sub, :identifier

    add_column :users, :login_type, :string, default: "google", null: false
    add_column :users, :status, :string, default: "active", null: false

    remove_index :users, name: "index_users_on_google_sub", if_exists: true
    add_index :users, [ :login_type, :identifier ], unique: true

    create_table :ledgers do |t|
      t.string :name, null: false
      t.references :owner_user, null: false, foreign_key: { to_table: :users }
      t.string :status, null: false, default: "active"
      t.timestamps
    end

    create_table :ledger_memberships do |t|
      t.references :ledger, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :role, null: false, default: "member"
      t.string :status, null: false, default: "active"
      t.boolean :is_default, null: false, default: false
      t.timestamps
    end

    add_index :ledger_memberships, [ :ledger_id, :user_id ], unique: true
    add_index :ledger_memberships, [ :user_id, :is_default ]

    add_reference :expense_categories, :ledger, foreign_key: true
    add_column :expense_categories, :status, :string, default: "active", null: false

    add_reference :expense_collections, :ledger, foreign_key: true
    add_column :expense_collections, :status, :string, default: "active", null: false

    add_reference :expense_items, :ledger, foreign_key: true
    add_column :expense_items, :status, :string, default: "active", null: false

    MigrationUser.reset_column_information
    MigrationLedger.reset_column_information
    MigrationLedgerMembership.reset_column_information
    MigrationExpenseCategory.reset_column_information
    MigrationExpenseCollection.reset_column_information
    MigrationExpenseItem.reset_column_information

    backfill_ledgers_and_memberships!

    change_column_null :expense_categories, :ledger_id, false
    change_column_null :expense_collections, :ledger_id, false
    change_column_null :expense_items, :ledger_id, false
  end

  def down
    remove_column :expense_items, :status
    remove_reference :expense_items, :ledger, foreign_key: true

    remove_column :expense_collections, :status
    remove_reference :expense_collections, :ledger, foreign_key: true

    remove_column :expense_categories, :status
    remove_reference :expense_categories, :ledger, foreign_key: true

    remove_index :ledger_memberships, [ :user_id, :is_default ]
    drop_table :ledger_memberships
    drop_table :ledgers

    remove_index :users, column: [ :login_type, :identifier ]
    add_index :users, :identifier, unique: true, name: "index_users_on_google_sub"

    remove_column :users, :status
    remove_column :users, :login_type
    rename_column :users, :identifier, :google_sub
  end

  private

  def backfill_ledgers_and_memberships!
    MigrationUser.find_each do |user|
      ledger = MigrationLedger.create!(
        name: default_ledger_name_for(user),
        owner_user_id: user.id,
        status: "active"
      )

      MigrationLedgerMembership.create!(
        ledger_id: ledger.id,
        user_id: user.id,
        role: "owner",
        status: "active",
        is_default: true
      )

      MigrationExpenseCategory.where(user_id: user.id).update_all(ledger_id: ledger.id, status: "active")
      MigrationExpenseCollection.where(user_id: user.id).update_all(ledger_id: ledger.id, status: "active")
      MigrationExpenseItem.where(user_id: user.id).update_all(ledger_id: ledger.id, status: "active")
    end
  end

  def default_ledger_name_for(user)
    base_name = user.name.presence || user.email.presence || "Ledger"
    "#{base_name} Ledger"
  end
end
