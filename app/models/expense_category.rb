class ExpenseCategory < ApplicationRecord
  include SoftDeletable

  belongs_to :user
  belongs_to :ledger

  has_many :expense_collections, -> { active }, dependent: :restrict_with_exception
  has_many :expense_items, -> { active }, dependent: :restrict_with_exception

  validates :name, presence: true
  validates :icon, presence: true
  validates :name, uniqueness: { scope: :ledger_id, conditions: -> { active } }

  def soft_delete!
    if expense_collections.active.exists? || expense_items.active.exists?
      errors.add(:base, "Category is still referenced by active records")
      raise ActiveRecord::RecordInvalid, self
    end

    super
  end
end
