module SoftDeletable
  extend ActiveSupport::Concern

  STATUS_ACTIVE = "active".freeze
  STATUS_DELETED = "deleted".freeze

  included do
    scope :active, -> { where(status: STATUS_ACTIVE) }
    scope :deleted, -> { where(status: STATUS_DELETED) }

    validates :status, presence: true, inclusion: { in: [ STATUS_ACTIVE, STATUS_DELETED ] }
  end

  def active?
    status == STATUS_ACTIVE
  end

  def deleted?
    status == STATUS_DELETED
  end

  def soft_delete!
    update!(status: STATUS_DELETED)
  end
end
