class RemovePasskeysAndWebauthnFromUsers < ActiveRecord::Migration[8.1]
  def up
    drop_table :passkeys, if_exists: true

    if column_exists?(:users, :webauthn_id)
      remove_index :users, :webauthn_id if index_exists?(:users, :webauthn_id)
      remove_column :users, :webauthn_id
    end
  end

  def down
    add_column :users, :webauthn_id, :string unless column_exists?(:users, :webauthn_id)
    add_index :users, :webauthn_id, unique: true unless index_exists?(:users, :webauthn_id)

    return if table_exists?(:passkeys)

    create_table :passkeys do |t|
      t.references :user, null: false, foreign_key: true
      t.string :external_id, null: false
      t.text :public_key, null: false
      t.bigint :sign_count, null: false, default: 0
      t.string :nickname
      t.string :status, null: false, default: "active"
      t.datetime :last_used_at
      t.timestamps
    end

    add_index :passkeys, :external_id, unique: true
    add_index :passkeys, [ :user_id, :status ]
  end
end
