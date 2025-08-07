class ApplicationInteractor
  include Interactor

  class << self
    def parameters(*params)
      params.each do |param|
        define_method(param) do
          context.public_send(param)
        end
      end
    end
  end

  def fail!(error_type, message)
    context.fail!(error: { type: error_type, message: message })
  end
end
