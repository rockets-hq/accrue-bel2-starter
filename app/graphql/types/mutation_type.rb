# frozen_string_literal: true

module Types
  class MutationType < Types::BaseObject
    field :login, mutation: Mutations::Login
    field :register, mutation: Mutations::Register
    field :purchase_gift_card, mutation: Mutations::PurchaseGiftCard
  end
end
