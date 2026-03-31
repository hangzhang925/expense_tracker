class User < ApplicationRecord
  has_many :expense_categories, dependent: :destroy
  has_many :expense_collections, dependent: :destroy
  has_many :expense_items, dependent: :destroy

  normalizes :email, with: ->(email) { email.to_s.strip.downcase }

  validates :email, presence: true, uniqueness: true
  validates :google_sub, presence: true, uniqueness: true
  validates :name, presence: true
end
