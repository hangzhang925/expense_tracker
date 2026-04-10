class AiMessage < ApplicationRecord
  ROLE_USER = "user".freeze
  ROLE_ASSISTANT = "assistant".freeze
  ROLE_TOOL = "tool".freeze
  ROLES = [ ROLE_USER, ROLE_ASSISTANT, ROLE_TOOL ].freeze

  STATUS_PENDING = "pending".freeze
  STATUS_COMPLETED = "completed".freeze
  STATUSES = [ STATUS_PENDING, STATUS_COMPLETED ].freeze

  MAX_ATTACHMENT_SIZE = ExpenseItem::MAX_RECEIPT_SIZE
  ALLOWED_ATTACHMENT_TYPES = ExpenseItem::ALLOWED_RECEIPT_TYPES

  belongs_to :ai_thread
  has_many_attached :attachments

  validates :role, inclusion: { in: ROLES }
  validates :status, inclusion: { in: STATUSES }
  validate :attachments_are_valid

  private

  def attachments_are_valid
    attachments.each do |attachment|
      unless ALLOWED_ATTACHMENT_TYPES.include?(attachment.blob.content_type)
        errors.add(:attachments, "must be PNG, JPEG, WebP, or HEIC")
      end

      if attachment.blob.byte_size > MAX_ATTACHMENT_SIZE
        errors.add(:attachments, "must be 10MB or smaller")
      end
    end
  end
end
