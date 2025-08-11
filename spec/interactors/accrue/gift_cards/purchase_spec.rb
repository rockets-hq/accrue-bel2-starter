require 'rails_helper'

RSpec.configure do |config|
  config.use_transactional_fixtures = false
end

RSpec.describe Accrue::GiftCards::Purchase do
  let(:user) do
    user = create(:user)
    fund_user_account(user, 10_000)
    user
  end

  let(:gift_card) { create(:gift_card, price: 2500) }

  describe '#call' do
    context 'with valid parameters' do
      subject(:result) { Accrue::GiftCards::Purchase.call(user: user, amount: gift_card.price, gift_card: gift_card) }

      it 'succeeds' do
        expect(result).to be_success
      end

      it 'creates a gift card order' do
        expect { result }.to change(GiftCardOrder, :count).by(1)
      end

      let(:order) { GiftCardOrder.last }

      it 'creates a gift card order with completed status' do
        result
        expect(result).to be_success
        expect(order).not_to be_nil
        expect(order.status).to eq('completed')
      end

      it 'calculates and sets the correct fee' do
        result
        expect(order.fee).to eq(25)
      end

      it 'returns the gift card order' do
        expect(result.gift_card_order).to be_a(GiftCardOrder)
        expect(result.gift_card_order).to be_persisted
      end

      it 'deducts the correct total amount from user balance' do
        expect {
          result
        }.to change {
          user.account(:primary).balance.cents
        }.by(-(2500 + 25))
      end

      it 'transfers funds through the outgoing account' do
        expect(DoubleEntry).to receive(:transfer).with(
          Money.new(2525, Money.default_currency),
          hash_including(
            from: user.account(:primary),
            to: user.account(:outgoing),
            code: :gift_card_purchase
          )
        ).and_call_original

        expect(DoubleEntry).to receive(:transfer).with(
          Money.new(25, Money.default_currency),
          hash_including(
            from: user.account(:outgoing),
            to: DoubleEntry::Account.account(:gift_card_revenue),
            code: :gift_card_fee
          )
        ).and_call_original

        result
      end
    end

    context 'with insufficient funds' do
      let(:poor_user) do
        user = create(:user)
        fund_user_account(user, 1000)
        user
      end

      subject(:result) { described_class.call(user: poor_user, amount: gift_card.price, gift_card: gift_card) }

      it 'fails' do
        expect(result).to be_failure
      end

      it 'returns insufficient_funds error' do
        expect(result.error[:type]).to eq(:insufficient_funds)
        expect(result.error[:message]).to be_present
      end

      it 'does not create a gift card order' do
        expect { result }.not_to change(GiftCardOrder, :count)
      end

      it 'does not deduct from user balance' do
        expect {
          result
        }.not_to change {
          poor_user.account(:primary).balance.cents
        }
      end
    end

    context 'with exactly enough funds' do
      let(:exact_user) do
        user = create(:user)
        fund_user_account(user, 2525)
        user
      end

      subject(:result) { described_class.call(user: exact_user, amount: gift_card.price, gift_card: gift_card) }
      it 'succeeds' do
        expect(result).to be_success
      end

      it 'leaves user with zero balance' do
        result
        expect(exact_user.account(:primary).balance.cents).to eq(0)
      end
    end

    context 'with invalid amount' do
      let(:valid_user) do
        user = create(:user)
        fund_user_account(user, 10000)
        user
      end

      context 'with zero amount' do
        subject(:result) { described_class.call(user: valid_user, amount: 0, gift_card: gift_card) }

        it 'fails' do
          expect(result).to be_failure
        end

        it 'returns invalid_amount error' do
          expect(result.error[:type]).to eq(:invalid_amount)
          expect(result.error[:message]).to be_present
        end

        it 'does not create a gift card order' do
          expect { result }.not_to change(GiftCardOrder, :count)
        end

        it 'does not deduct from user balance' do
          expect {
            result
          }.not_to change {
            valid_user.account(:primary).balance.cents
          }
        end
      end

      context 'with negative amount' do
        subject(:result) { described_class.call(user: valid_user, amount: -100, gift_card: gift_card) }

        it 'fails' do
          expect(result).to be_failure
        end

        it 'returns invalid_amount error' do
          expect(result.error[:type]).to eq(:invalid_amount)
          expect(result.error[:message]).to be_present
        end

        it 'does not create a gift card order' do
          expect { result }.not_to change(GiftCardOrder, :count)
        end
      end
    end

    context 'with invalid parameters' do
      context 'without user' do
        subject(:result) { described_class.call(user: nil, amount: gift_card.price, gift_card: gift_card) }

        it 'fails' do
          expect(result).to be_failure
        end

        it 'returns transaction_failed error' do
          puts "ERROR: #{result.error.inspect}"
          expect(result.error[:type]).to eq(:transaction_failed)
          expect(result.error[:message]).to be_present
       end

        it 'does not create a gift card order' do
          expect { result }.not_to change(GiftCardOrder, :count)
        end
      end

      context 'without gift_card' do
        subject(:result) { described_class.call(user: user, amount: 2500, gift_card: nil) }

        it 'fails' do
          expect(result).to be_failure
        end

        it 'returns transaction_failed error' do
          puts "ERROR: #{result.error.inspect}"
          expect(result.error[:type]).to eq(:transaction_failed)
          expect(result.error[:message]).to be_present
        end

        it 'does not create a gift card order' do
          expect { result }.not_to change(GiftCardOrder, :count)
        end
      end
    end

    context 'when transaction fails' do
      let(:prefunded_user) do
        user = create(:user)
        fund_user_account(user, 10_000)
        user
      end
      
      before do
        prefunded_user
        allow(DoubleEntry).to receive(:transfer).and_raise(StandardError, 'Transfer failed')
      end

      subject(:result) { described_class.call(user: prefunded_user, amount: gift_card.price, gift_card: gift_card) }

      it 'fails' do
        expect(result).to be_failure
      end

      it 'returns an error' do
        expect(result.error[:type]).not_to be_nil
        expect(result.error[:message]).to be_present
      end

      it 'does not create a gift card order' do
        expect { result }.not_to change(GiftCardOrder, :count)
      end

      it 'rolls back any balance changes' do
        expect {
          result
        }.not_to change {
          prefunded_user.account(:primary).balance.cents
        }
      end
    end

    context 'with large gift card amount' do
      let(:expensive_gift_card) { create(:gift_card, price: 100000) }

      let(:rich_user) do
        user = create(:user)
        fund_user_account(user, 200000)
        user
      end

      subject(:result) { described_class.call(user: rich_user, amount: expensive_gift_card.price, gift_card: expensive_gift_card) }

      it 'succeeds' do
        expect(result).to be_success
      end

      it 'calculates correct fee for large amount' do
        result
        order = GiftCardOrder.last
        expect(order.fee).to eq(1000)
      end

      it 'deducts correct total for large amount' do
        expect {
          result
        }.to change {
          rich_user.account(:primary).balance.cents
        }.by(-101000)
      end
    end
  end
end
