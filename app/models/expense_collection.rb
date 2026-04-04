class ExpenseCollection < ApplicationRecord
  include SoftDeletable

  belongs_to :user
  belongs_to :ledger
  belongs_to :expense_category, optional: true

  has_many :expense_items, -> { active }, dependent: :nullify

  validates :name, presence: true
  validates :total, numericality: { greater_than_or_equal_to: 0 }
  validate :category_belongs_to_ledger

  def display_date
    end_date || start_date || created_at.to_date
  end

  def soft_delete!
    transaction do
      expense_items.active.find_each do |item|
        item.update!(expense_collection_id: nil)
      end
      super
    end
  end

  private

  def category_belongs_to_ledger
    return if expense_category.blank? || ledger.blank?
    return if expense_category.global? || expense_category.ledger_id == ledger_id

    errors.add(:expense_category, "must belong to the same ledger")
  end
end
