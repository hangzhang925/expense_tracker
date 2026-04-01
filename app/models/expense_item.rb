class ExpenseItem < ApplicationRecord
  include SoftDeletable

  MAX_RECEIPT_SIZE = 10.megabytes
  ALLOWED_RECEIPT_TYPES = %w[image/png image/jpeg image/webp image/heic].freeze

  belongs_to :user
  belongs_to :ledger
  belongs_to :expense_category
  belongs_to :expense_collection, optional: true

  has_many_attached :receipts

  validates :name, presence: true
  validates :amount, numericality: { greater_than: 0 }
  validates :expense_date, presence: true
  validate :category_belongs_to_ledger
  validate :collection_belongs_to_ledger
  validate :collection_category_matches_item_category
  validate :receipts_are_valid

  after_save_commit :recalculate_related_collections_after_save

  def receipt_urls
    receipts.map do |receipt|
      Rails.application.routes.url_helpers.rails_blob_path(receipt, only_path: true)
    end
  end

  def soft_delete!
    transaction do
      target_collection_id = expense_collection_id
      update!(status: "deleted")
      Collections::RecalculateTotals.call(target_collection_id) if target_collection_id
    end
  end

  private

  def category_belongs_to_ledger
    return if expense_category.blank? || ledger.blank?
    return if expense_category.ledger_id == ledger_id

    errors.add(:expense_category, "must belong to the same ledger")
  end

  def collection_belongs_to_ledger
    return if expense_collection.blank? || ledger.blank?
    return if expense_collection.ledger_id == ledger_id

    errors.add(:expense_collection, "must belong to the same ledger")
  end

  def collection_category_matches_item_category
    return if expense_collection.blank? || expense_category.blank?
    return if expense_collection.expense_category_id == expense_category_id

    errors.add(:expense_category, "must match the collection category")
  end

  def receipts_are_valid
    receipts.each do |receipt|
      unless ALLOWED_RECEIPT_TYPES.include?(receipt.blob.content_type)
        errors.add(:receipts, "must be PNG, JPEG, WebP, or HEIC")
      end

      if receipt.blob.byte_size > MAX_RECEIPT_SIZE
        errors.add(:receipts, "must be 10MB or smaller")
      end
    end
  end

  def recalculate_related_collections_after_save
    collection_ids = [ expense_collection_id ]
    if saved_change_to_expense_collection_id?
      collection_ids << expense_collection_id_before_last_save
    end

    collection_ids.compact.uniq.each do |collection_id|
      Collections::RecalculateTotals.call(collection_id)
    end
  end
end
