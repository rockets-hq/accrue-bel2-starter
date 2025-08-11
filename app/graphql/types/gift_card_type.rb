module Types
  class GiftCardType < Types::BaseObject
    field :id, ID, null: false
    field :slug, String, null: false
    field :name, String, null: false
    field :price, Integer, null: false
    field :price_in_dollars, Float, null: false
  end
end
