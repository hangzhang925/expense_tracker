class Ledger < ApplicationRecord
  include SoftDeletable

  belongs_to :owner_user, class_name: "User"

  has_many :ledger_memberships, -> { active }, dependent: :restrict_with_exception
  has_many :all_ledger_memberships, class_name: "LedgerMembership", dependent: :restrict_with_exception
  has_many :users, through: :ledger_memberships
  has_many :expense_categories, -> { active }, dependent: :restrict_with_exception
  has_many :expense_collections, -> { active }, dependent: :restrict_with_exception
  has_many :expense_items, -> { active }, dependent: :restrict_with_exception
  has_many :ai_threads, dependent: :restrict_with_exception
  has_many :expense_entry_drafts, dependent: :restrict_with_exception

  validates :name, presence: true
  validate :active_name_must_be_unique_per_owner

  def create_owner_membership!
    membership = all_ledger_memberships.find_or_initialize_by(user_id: owner_user_id)
    membership.role = LedgerMembership::ROLES.first
    membership.status = SoftDeletable::STATUS_ACTIVE
    membership.is_default = owner_user.active_ledger_memberships.blank?
    membership.save!
    owner_user.ensure_default_membership!
    membership
  end

  def soft_delete!
    transaction do
      update!(status: SoftDeletable::STATUS_DELETED)
      all_ledger_memberships.active.find_each(&:soft_delete!)
    end
  end

  private

  def active_name_must_be_unique_per_owner
    return unless active?
    return if owner_user_id.blank? || name.blank?

    scope = self.class.active.where(owner_user_id:, name:)
    scope = scope.where.not(id:) if persisted?
    return unless scope.exists?

    errors.add(:name, "has already been taken for this owner")
  end
end
