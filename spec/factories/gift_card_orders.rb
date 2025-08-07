FactoryBot.define do
  factory :gift_card_order do
    user
    gift_card
    status { 'pending' }
    fee { gift_card.present? ? (gift_card.price * 0.01).to_i : 100 }
  end
end
