module Queries
  class GiftCards < Queries::BaseQuery
    type [Types::GiftCardType], null: false

    def resolve
      GiftCard.all
    end
  end
end
