module Mutations
  class Login < BaseMutation
    argument :username, String, required: true
    argument :password, String, required: true

    field :token, String, null: true
    field :user, Types::UserType, null: true

    def execute(username:, password:)
      user = User.authenticate_by(username: username.downcase.strip, password: password)
      
      unless user
        return respond 401, error: { message: "Invalid credentials" }
      end

      token = JwtService.encode(user_id: user.id)
      respond 200, token: token, user: user
    end
  end
end
