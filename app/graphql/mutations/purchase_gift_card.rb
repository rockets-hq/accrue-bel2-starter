module Mutations
  class PurchaseGiftCard < BaseMutation
    description "Purchase a gift card using user's account balance"

    argument :gift_card_id, ID, required: true
    argument :user_id, ID, required: false

    field :gift_card_order, Types::GiftCardOrderType, null: true

    def execute(gift_card_id:, user_id: nil)
      ensure_authorized!
      
      gift_card = GiftCard.find(gift_card_id)
      user = user_id ? User.find(user_id) : current_user # REMINDER: ask Clinton why not using current_user directly
      result = Accrue::GiftCards::Purchase.call(user: user, amount: gift_card.price, gift_card: gift_card)

      return respond 500, error: { message: result.error[:message] } if result.failure? && result.error[:type] == :transaction_failed
      return respond 422, error: { message: result.error[:message] } if result.failure?
      
      respond 200, gift_card_order: result.gift_card_order
    end
  end
end
