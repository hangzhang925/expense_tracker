class ExpenseEntryDraft < ApplicationRecord
  STATUS_DRAFT = "draft".freeze
  STATUS_READY = "ready".freeze
  STATUS_CONFIRMED = "confirmed".freeze
  STATUS_DELETED = "deleted".freeze
  STATUSES = [ STATUS_DRAFT, STATUS_READY, STATUS_CONFIRMED, STATUS_DELETED ].freeze

  belongs_to :user
  belongs_to :ledger
  belongs_to :ai_thread
  belongs_to :source_message, class_name: "AiMessage", optional: true
  belongs_to :expense_category, optional: true
  belongs_to :expense_collection, optional: true
  belongs_to :confirmed_expense_item, class_name: "ExpenseItem", optional: true

  has_many_attached :receipts

  validates :status, inclusion: { in: STATUSES }
  validate :category_belongs_to_ledger
  validate :collection_belongs_to_ledger
  validate :receipts_are_valid

  scope :active, -> { where(status: [ STATUS_DRAFT, STATUS_READY ]) }

  def ready_for_confirmation?
    active? && merchant_name.present? && amount.present? && expense_date.present? && expense_category.present?
  end

  def active?
    [ STATUS_DRAFT, STATUS_READY ].include?(status)
  end

  def confirmed?
    status == STATUS_CONFIRMED
  end

  def deleted?
    status == STATUS_DELETED
  end

  def sync_status!
    update!(status: ready_for_confirmation? ? STATUS_READY : STATUS_DRAFT)
  end

  def soft_delete!
    update!(status: STATUS_DELETED)
  end

  def confirm!
    raise ActiveRecord::RecordInvalid, self unless ready_for_confirmation?

    transaction do
      item = if confirmed_expense_item
        confirmed_expense_item
      else
        ledger.expense_items.create!(
          user:,
          merchant: merchant_name,
          amount:,
          expense_date:,
          expense_category:,
          expense_collection:,
          notes:,
          metadata: metadata.merge(
            "source" => "ai",
            "ai_thread_id" => ai_thread_id,
            "expense_entry_draft_id" => id
          )
        )
      end

      item.receipts.attach(receipts.blobs) if receipts.attached?
      update!(status: STATUS_CONFIRMED, confirmed_expense_item: item)
      item
    end
  end

  def attach_to_expense_item!(expense_item)
    transaction do
      expense_item.receipts.attach(receipts.blobs) if receipts.attached?
      update!(status: STATUS_CONFIRMED, confirmed_expense_item: expense_item)
      expense_item
    end
  end

  private

  def category_belongs_to_ledger
    return if expense_category.blank?
    return if expense_category.global? || expense_category.ledger_id == ledger_id

    errors.add(:expense_category, "must belong to the same ledger")
  end

  def collection_belongs_to_ledger
    return if expense_collection.blank?
    return if expense_collection.ledger_id == ledger_id

    errors.add(:expense_collection, "must belong to the same ledger")
  end

  def receipts_are_valid
    receipts.each do |receipt|
      unless ExpenseItem::ALLOWED_RECEIPT_TYPES.include?(receipt.blob.content_type)
        errors.add(:receipts, "must be PNG, JPEG, WebP, or HEIC")
      end

      if receipt.blob.byte_size > ExpenseItem::MAX_RECEIPT_SIZE
        errors.add(:receipts, "must be 10MB or smaller")
      end
    end
  end
end
