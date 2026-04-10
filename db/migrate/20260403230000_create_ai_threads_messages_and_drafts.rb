class CreateAiThreadsMessagesAndDrafts < ActiveRecord::Migration[8.1]
  def change
    create_table :ai_threads do |t|
      t.references :user, null: false, foreign_key: true
      t.references :ledger, null: false, foreign_key: true
      t.string :title, null: false, default: "New expense"
      t.string :status, null: false, default: "active"
      t.datetime :last_message_at

      t.timestamps
    end

    create_table :ai_messages do |t|
      t.references :ai_thread, null: false, foreign_key: true
      t.string :role, null: false
      t.text :content, null: false, default: ""
      t.string :status, null: false, default: "completed"
      t.string :tool_name
      t.json :tool_payload, null: false, default: {}

      t.timestamps
    end

    create_table :expense_entry_drafts do |t|
      t.references :user, null: false, foreign_key: true
      t.references :ledger, null: false, foreign_key: true
      t.references :ai_thread, null: false, foreign_key: true
      t.references :source_message, foreign_key: { to_table: :ai_messages }
      t.references :expense_category, foreign_key: true
      t.references :confirmed_expense_item, foreign_key: { to_table: :expense_items }
      t.string :merchant_name
      t.decimal :amount, precision: 12, scale: 2
      t.date :expense_date
      t.text :notes
      t.string :status, null: false, default: "draft"
      t.boolean :needs_receipt
      t.boolean :has_receipt
      t.json :metadata, null: false, default: {}

      t.timestamps
    end

    add_index :ai_threads, [ :ledger_id, :last_message_at ]
    add_index :ai_threads, [ :user_id, :status ]
    add_index :ai_messages, [ :ai_thread_id, :created_at ]
    add_index :expense_entry_drafts, [ :ai_thread_id, :status ]
    add_index :expense_entry_drafts, [ :ledger_id, :status ]
  end
end
