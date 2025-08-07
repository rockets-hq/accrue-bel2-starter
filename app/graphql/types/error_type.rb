module Types
  class ErrorType < Types::BaseObject
    field :property, String, null: true
    field :message, String, null: false
  end
end
