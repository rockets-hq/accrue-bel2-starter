module Authentication
  extend ActiveSupport::Concern

  def current_user
    @current_user ||= authenticate_user
  end

  private

  def authenticate_user
    token = extract_token_from_header
    return nil unless token

    decoded_token = JwtService.decode(token)
    return nil unless decoded_token

    user_id = decoded_token[:user_id]
    User.find_by(id: user_id)
  rescue ActiveRecord::RecordNotFound
    nil
  end

  def extract_token_from_header
    auth_header = request.headers['Authorization']
    return nil unless auth_header

    token = auth_header.split(' ').last
    token if auth_header.start_with?('Bearer ')
  end

  def require_authentication!
    render json: { error: { message: 'Authentication required' } }, status: :unauthorized unless current_user
  end
end
