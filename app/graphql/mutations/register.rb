module Mutations
  class Register < BaseMutation
    argument :username, String, required: true
    argument :password, String, required: true

    field :token, String, null: true
    field :user, Types::UserType, null: true

    def execute(username:, password:)
      user = User.new(username: username, password: password)
      
      unless user.save
        return respond 422, error: user.errors
      end

      token = JwtService.encode(user_id: user.id)
      respond 201, token: token, user: user
    end
  end
end
