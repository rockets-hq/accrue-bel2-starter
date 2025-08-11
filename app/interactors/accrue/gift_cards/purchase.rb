module Accrue
  module GiftCards
    class Purchase < ApplicationInteractor
      parameters :user, :amount, :gift_card

      def call
        validate_amount!
        calculate_total_with_fee!
        check_sufficient_funds!

        DoubleEntry.lock_accounts(
          user.account(AccountType::User::PRIMARY),
          user.account(AccountType::User::OUTGOING),
          DoubleEntry::Account.account(AccountType::Internal::GIFT_CARD_REVENUE)
        ) do
          process_payment!
          create_order!
        end
      rescue StandardError => e
        raise e if e.is_a?(Interactor::Failure)
        fail!(:transaction_failed, e.message)
      end

      private

      attr_reader :fee, :total_amount

      def validate_amount!
        if amount.nil? || amount <= 0
          fail!(:invalid_amount, "Amount must be greater than zero")
        end
      end

      def calculate_total_with_fee!
        @fee = (amount * 0.01).to_i
        @total_amount = amount + @fee
      end

      def check_sufficient_funds!
        user_balance = user.account(:primary).balance.cents

        if user_balance < total_amount
          fail!(:insufficient_funds,
                "Insufficient funds. Required: $#{total_amount / 100.0}, Available: $#{user_balance / 100.0}")
        end
      end

      def process_payment!
        DoubleEntry.transfer(
          Money.new(total_amount, Money.default_currency),
          from: user.account(AccountType::User::PRIMARY),
          to: user.account(AccountType::User::OUTGOING),
          code: TransactionCode::GIFT_CARD_PURCHASE
        )

        DoubleEntry.transfer(
          Money.new(fee, Money.default_currency),
          from: user.account(AccountType::User::OUTGOING),
          to: DoubleEntry::Account.account(AccountType::Internal::GIFT_CARD_REVENUE),
          code: TransactionCode::GIFT_CARD_FEE
        )
      end

      def create_order!
        context.gift_card_order = GiftCardOrder.create!(
          user: user,
          gift_card: gift_card,
          status: :completed,
          fee: fee
        )
      end
    end
  end
end
