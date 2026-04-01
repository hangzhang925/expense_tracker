class LedgerMembership < ApplicationRecord
  include SoftDeletable

  ROLES = %w[owner member].freeze

  belongs_to :ledger
  belongs_to :user

  validates :role, inclusion: { in: ROLES }
  validates :user_id, uniqueness: { scope: :ledger_id }
  validate :single_default_per_user
  validate :ledger_must_be_active
  validate :user_must_be_active

  scope :default_first, -> { order(is_default: :desc, created_at: :asc) }
  scope :with_active_ledger, -> { joins(:ledger).merge(Ledger.active) }

  after_commit :ensure_user_default_membership!, if: :saved_change_to_status?

  def soft_delete!
    transaction do
      update!(status: "deleted", is_default: false)
      ensure_user_has_default_membership!
    end
  end

  def self.set_default!(user:, ledger:)
    transaction do
      active.with_active_ledger.where(user_id: user.id).update_all(is_default: false, updated_at: Time.current)
      active.with_active_ledger.find_by!(user_id: user.id, ledger_id: ledger.id).update!(is_default: true)
    end
  end

  private

  def single_default_per_user
    return unless is_default?

    scope = self.class.active.where(user_id: user_id, is_default: true)
    scope = scope.where.not(id: id) if persisted?
    errors.add(:is_default, "has already been taken") if scope.exists?
  end

  def ensure_user_default_membership!
    ensure_user_has_default_membership! if deleted? || !is_default?
  end

  def ensure_user_has_default_membership!
    return if self.class.active.with_active_ledger.exists?(user_id: user_id, is_default: true)

    fallback = self.class.active.with_active_ledger.where(user_id: user_id).order(:created_at, :id).first
    fallback&.update!(is_default: true)
  end

  def ledger_must_be_active
    return unless active?
    return if ledger.blank? || ledger.active?

    errors.add(:ledger, "must be active")
  end

  def user_must_be_active
    return unless active?
    return if user.blank? || user.active?

    errors.add(:user, "must be active")
  end
end
