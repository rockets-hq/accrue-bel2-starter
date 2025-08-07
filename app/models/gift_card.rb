class GiftCard < ApplicationRecord
  has_many :gift_card_orders, dependent: :restrict_with_error

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: true
  validates :price, presence: true, numericality: { greater_than: 0 }

  def price_in_dollars
    price / 100.0
  end
end
