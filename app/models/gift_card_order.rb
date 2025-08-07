class GiftCardOrder < ApplicationRecord
  belongs_to :user
  belongs_to :gift_card

  validates :status, presence: true
  validates :fee, presence: true, numericality: { greater_than_or_equal_to: 0 }

  enum :status, %w[pending completed failed].index_by(&:itself)

  def calculate_fee
    return 0 unless gift_card.present?
    (gift_card.price * 0.01).to_i # 1% fee, rounded down
  end
end
