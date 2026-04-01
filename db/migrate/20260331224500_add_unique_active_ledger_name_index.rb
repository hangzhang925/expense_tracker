class AddUniqueActiveLedgerNameIndex < ActiveRecord::Migration[8.1]
  class MigrationLedger < ActiveRecord::Base
    self.table_name = "ledgers"
  end

  def up
    deduplicate_active_ledgers!

    add_index :ledgers, [ :owner_user_id, :name ],
      unique: true,
      where: "status = 'active'",
      name: "index_ledgers_on_owner_user_id_and_name_active"
  end

  def down
    remove_index :ledgers, name: "index_ledgers_on_owner_user_id_and_name_active"
  end

  private

  def deduplicate_active_ledgers!
    MigrationLedger.reset_column_information

    duplicate_groups = MigrationLedger.where(status: "active")
      .group(:owner_user_id, :name)
      .having("COUNT(*) > 1")
      .count

    duplicate_groups.each_key do |owner_user_id, name|
      ledgers = MigrationLedger.where(owner_user_id:, name:, status: "active").order(:id).to_a
      ledgers.drop(1).each do |ledger|
        ledger.update_columns(status: "deleted", updated_at: Time.current)
      end
    end
  end
end
