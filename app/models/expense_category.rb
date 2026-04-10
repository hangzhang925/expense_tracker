class ExpenseCategory < ApplicationRecord
  include SoftDeletable

  DEFAULT_ICON = "•".freeze
  SCOPE_GLOBAL = "global".freeze
  SCOPE_CUSTOM = "custom".freeze

  BUILT_IN_ICON_NAMES = %w[utensils car plane bolt heart home gift wallet stroller gamepad pill paw tag].freeze

  GLOBAL_DEFAULTS = [
    { name: "Dining", icon: "🍽️" },
    { name: "Pets", icon: "🐾" },
    { name: "Travel", icon: "✈️" },
    { name: "Household", icon: "🧴" },
    { name: "Medical", icon: "💊" },
    { name: "Fuel", icon: "⛽" },
    { name: "Entertainment", icon: "🎮" },
    { name: "Childcare", icon: "🍼" },
    { name: "Gifts", icon: "🎁" },
  ].freeze

  belongs_to :user, optional: true
  belongs_to :ledger, optional: true

  has_many :expense_collections, -> { active }, dependent: :restrict_with_exception
  has_many :expense_items, -> { active }, dependent: :restrict_with_exception

  scope :global_scope, -> { where(scope_kind: SCOPE_GLOBAL) }
  scope :custom_scope, -> { where(scope_kind: SCOPE_CUSTOM) }
  scope :for_ledger, ->(ledger) { global_scope.or(custom_scope.where(ledger_id: ledger.id)) }

  before_validation :apply_defaults

  validates :name, presence: true
  validates :icon, presence: true
  validate :scope_integrity
  validate :name_is_unique_for_scope
  validate :icon_is_single_symbol

  def soft_delete!
    if expense_collections.active.exists? || expense_items.active.exists?
      errors.add(:base, "Category is still referenced by active records")
      raise ActiveRecord::RecordInvalid, self
    end

    super
  end

  def global?
    scope_kind == SCOPE_GLOBAL
  end

  def custom?
    scope_kind == SCOPE_CUSTOM
  end

  private

  def apply_defaults
    self.name = name.to_s.strip
    self.scope_kind = SCOPE_CUSTOM if scope_kind.blank?
    self.icon = icon.to_s.strip
    self.icon = DEFAULT_ICON if icon.blank?
  end

  def scope_integrity
    if global?
      errors.add(:ledger, "must be blank for global categories") if ledger_id.present?
      errors.add(:user, "must be blank for global categories") if user_id.present?
      return
    end

    errors.add(:ledger, "must exist for custom categories") if ledger.blank?
    errors.add(:user, "must exist for custom categories") if user.blank?
  end

  def name_is_unique_for_scope
    return if name.blank?

    normalized_name = name.strip.downcase
    scope = self.class.active.where("LOWER(TRIM(name)) = ?", normalized_name)
    scope = if global?
      scope.where(scope_kind: SCOPE_GLOBAL)
    else
      return if ledger_id.blank?

      scope.where(scope_kind: SCOPE_CUSTOM, ledger_id:)
    end

    scope = scope.where.not(id:) if persisted?
    errors.add(:name, "has already been taken") if scope.exists?
  end

  def icon_is_single_symbol
    return if icon.blank?
    return if BUILT_IN_ICON_NAMES.include?(icon)

    symbols = icon.scan(/\X/)
    errors.add(:icon, "must be a single symbol or built-in icon name") unless symbols.length == 1
  end
end
