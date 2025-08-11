# frozen_string_literal: true

module Mutations
  class BaseMutation < GraphQL::Schema::RelayClassicMutation
    argument_class Types::BaseArgument
    field_class Types::BaseField
    input_object_class Types::BaseInputObject
    object_class Types::BaseObject

    field :status, Int, null: false
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      begin
        send(:execute, **args) if respond_to?(:execute)
      rescue ActiveRecord::RecordInvalid => e
        respond 422, error: { message: e.record.errors.full_messages }
      rescue ActiveRecord::RecordNotFound => e
        respond 404, error: { message: "#{e.model} not found" }
      rescue GraphQL::ExecutionError => e
        respond 401, error: { message: e.message }
      rescue => e
        Rails.logger.error "Mutation Error: #{e.message}"
        Rails.logger.error e.backtrace.join("\n")
        respond 500, error: { message: "Something went wrong, please try again later." }
      end
    end

    def respond(status, options = {})
      options[:errors] = options[:error].present? ?
        generate_errors(options[:error]) : options[:errors]

      { status: status, **options }
    end

    def current_user
      context[:current_user]
    end

    def ensure_authorized!
      raise GraphQL::ExecutionError, "Unauthorized" unless current_user
    end

    private

    def generate_errors(errors)
      errors = { message: errors } if errors.is_a?(String)
      errors = errors.to_hash if errors.is_a?(ActiveModel::Errors)
      errors = errors.map { |error| { message: error } } if errors.is_a?(Array)
      errors.map { |key, value| { property: key, message: value.is_a?(Array) ? value.join(", ") : value } }
    end
  end
end
