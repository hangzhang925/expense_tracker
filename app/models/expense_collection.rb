class ExpenseCollection < ApplicationRecord
  belongs_to :user
  belongs_to :expense_category
  has_many :expense_items, dependent: :nullify

  validates :name, presence: true
  validates :total, numericality: { greater_than_or_equal_to: 0 }
  validate :category_belongs_to_user

  def display_date
    end_date || start_date || created_at.to_date
  end

  private

  def category_belongs_to_user
    return if expense_category.blank? || user.blank?
    return if expense_category.user_id == user_id

    errors.add(:expense_category, "must belong to the same user")
  end
end
