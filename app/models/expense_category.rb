class ExpenseCategory < ApplicationRecord
  belongs_to :user
  has_many :expense_collections, dependent: :restrict_with_exception
  has_many :expense_items, dependent: :restrict_with_exception

  validates :name, presence: true
  validates :icon, presence: true
  validates :name, uniqueness: { scope: :user_id }
end
