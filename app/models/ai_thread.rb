class AiThread < ApplicationRecord
  STATUS_ACTIVE = "active".freeze
  STATUS_CLOSED = "closed".freeze

  belongs_to :user
  belongs_to :ledger

  has_many :messages, -> { order(created_at: :asc) }, class_name: "AiMessage", dependent: :destroy
  has_many :expense_entry_drafts, dependent: :destroy

  scope :active, -> { where(status: STATUS_ACTIVE) }
  scope :closed, -> { where(status: STATUS_CLOSED) }
  scope :recent_first, -> { order(last_message_at: :desc, updated_at: :desc) }

  validates :title, presence: true
  validates :status, inclusion: { in: [ STATUS_ACTIVE, STATUS_CLOSED ] }

  def active_draft
    expense_entry_drafts.where(status: [ ExpenseEntryDraft::STATUS_DRAFT, ExpenseEntryDraft::STATUS_READY ]).order(updated_at: :desc).first
  end

  def close!
    update!(status: STATUS_CLOSED)
  end

  def touch_last_message_at!
    touch(:last_message_at)
  end
end
