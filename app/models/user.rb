class User < ApplicationRecord
  include SoftDeletable

  LOGIN_TYPES = %w[google].freeze
  MAX_AVATAR_SIZE = 5.megabytes
  ALLOWED_AVATAR_TYPES = %w[image/png image/jpeg image/webp image/heic].freeze

  has_many :ledger_memberships, -> { active }, dependent: :restrict_with_exception
  has_many :all_ledger_memberships, class_name: "LedgerMembership", dependent: :restrict_with_exception
  has_many :ledgers, through: :ledger_memberships
  has_many :owned_ledgers, class_name: "Ledger", foreign_key: :owner_user_id, dependent: :restrict_with_exception
  has_many :expense_categories, dependent: :restrict_with_exception
  has_many :expense_collections, dependent: :restrict_with_exception
  has_many :expense_items, dependent: :restrict_with_exception
  has_many :ai_threads, dependent: :restrict_with_exception
  has_many :expense_entry_drafts, dependent: :restrict_with_exception
  has_one_attached :avatar

  normalizes :email, with: ->(email) { email.to_s.strip.downcase }

  validates :email, presence: true, uniqueness: true
  validates :login_type, presence: true, inclusion: { in: LOGIN_TYPES }
  validates :identifier, presence: true, uniqueness: { scope: :login_type }
  validates :name, presence: true
  validate :avatar_is_valid

  def active_ledger_memberships
    ledger_memberships.active.with_active_ledger.includes(:ledger)
  end

  def active_ledgers
    ledgers.merge(Ledger.active)
  end

  def default_membership
    active_ledger_memberships.find_by(is_default: true) ||
      active_ledger_memberships.sort_by(&:created_at).find { |membership| membership.ledger&.active? }
  end

  def default_ledger
    default_membership&.ledger
  end

  def ensure_default_membership!
    memberships = active_ledger_memberships.sort_by(&:created_at).select { |membership| membership.ledger&.active? }
    return if memberships.blank?
    return if memberships.any?(&:is_default?)

    memberships.first.update!(is_default: true)
  end

  def ensure_personal_ledger!
    return if active_ledger_memberships.exists?

    ledger = owned_ledgers.create!(name: "Default Ledger", status: SoftDeletable::STATUS_ACTIVE)
    ledger.create_owner_membership!
    ledger
  end

  private

  def avatar_is_valid
    return unless avatar.attached?

    unless ALLOWED_AVATAR_TYPES.include?(avatar.blob.content_type)
      errors.add(:avatar, "must be PNG, JPEG, WebP, or HEIC")
    end

    if avatar.blob.byte_size > MAX_AVATAR_SIZE
      errors.add(:avatar, "must be 5MB or smaller")
    end
  end
end
