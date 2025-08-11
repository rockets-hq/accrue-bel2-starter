require 'rails_helper'

RSpec.configure do |config|
  config.use_transactional_fixtures = false
end

RSpec.describe 'purchaseGiftCard mutation' do
  let(:user) { create(:user) }
  let(:gift_card) { create(:gift_card, price: 2500) }
  
  let(:mutation) do
    <<~GQL
      mutation($giftCardId: ID!, $userId: ID) {
        purchaseGiftCard(input: { giftCardId: $giftCardId, userId: $userId }) {
          status
          giftCardOrder {
            id
            status
            fee
            createdAt
            giftCard {
              id
              name
              price
            }
            user {
              id
              username
            }
          }
          errors {
            property
            message
          }
        }
      }
    GQL
  end

  let(:variables) { { giftCardId: gift_card.id.to_s } }
  
  def execute_mutation(context = {})
    AccrueSchema.execute(mutation, variables: variables, context: context)
  end

  context 'with authenticated user' do
    let(:context) { authenticated_context(user) }

    it 'successfully purchases a gift card' do
      fund_user_account(user, 10000)
      
      result = execute_mutation(context)
      
      expect(result['data']['purchaseGiftCard']['status']).to eq(200)
      expect(result['data']['purchaseGiftCard']['errors'] || []).to be_empty
      expect(result['data']['purchaseGiftCard']['giftCardOrder']).to be_present
    end

    it 'creates a gift card order with correct attributes' do
      fund_user_account(user, 10000)
      
      expect {
        execute_mutation(context)
      }.to change(GiftCardOrder, :count).by(1)
      
      result = execute_mutation(context)
      order_data = result['data']['purchaseGiftCard']['giftCardOrder']
      
      expect(order_data['status']).to eq('completed')
      expect(order_data['fee']).to eq(25)
      expect(order_data['giftCard']['id']).to eq(gift_card.id.to_s)
      expect(order_data['user']['id']).to eq(user.id.to_s)
    end

    it 'deducts the correct amount from user balance' do
      fund_user_account(user, 10000)
      initial_balance = user.account(:primary).balance.cents
      
      execute_mutation(context)
      
      new_balance = user.reload.account(:primary).balance.cents
      expect(new_balance).to eq(initial_balance - 2525)
    end

    context 'with insufficient funds' do
      let(:poor_user) { create(:user) }
      let(:context) { authenticated_context(poor_user) }

      it 'returns an error' do
        fund_user_account(poor_user, 1000)
        result = execute_mutation(context)
        
        expect(result['data']['purchaseGiftCard']['status']).to eq(422)
        expect(result['data']['purchaseGiftCard']['giftCardOrder']).to be_nil
        expect(result['data']['purchaseGiftCard']['errors']).not_to be_empty
        expect(result['data']['purchaseGiftCard']['errors'].first['message']).to be_present
      end

      it 'does not create a gift card order' do
        fund_user_account(poor_user, 1000)
        expect {
          execute_mutation(context)
        }.not_to change(GiftCardOrder, :count)
      end

      it 'does not deduct from user balance' do
        fund_user_account(poor_user, 1000)
        initial_balance = poor_user.account(:primary).balance.cents
        
        execute_mutation(context)
        
        new_balance = poor_user.reload.account(:primary).balance.cents
        expect(new_balance).to eq(initial_balance)
      end
    end

    context 'with invalid gift card ID' do
      let(:variables) { { giftCardId: '999999' } }

      it 'returns an error' do
        result = execute_mutation(context)
        
        expect(result['data']['purchaseGiftCard']['status']).to eq(404)
        expect(result['data']['purchaseGiftCard']['giftCardOrder']).to be_nil
        expect(result['data']['purchaseGiftCard']['errors']).not_to be_empty
        expect(result['data']['purchaseGiftCard']['errors'].first['message']).to be_present
      end

      it 'does not create a gift card order' do
        expect {
          execute_mutation(context)
        }.not_to change(GiftCardOrder, :count)
      end
    end
  end

  context 'without authentication' do
    let(:context) { {} }

    it 'returns an authentication error' do
      result = execute_mutation(context)
      
      expect(result['data']['purchaseGiftCard']['status']).to eq(401)
      expect(result['data']['purchaseGiftCard']['giftCardOrder']).to be_nil
      expect(result['data']['purchaseGiftCard']['errors'].first['message']).to be_present
    end

    it 'does not create a gift card order' do
      expect {
        execute_mutation(context)
      }.not_to change(GiftCardOrder, :count)
    end
  end

  context 'with exactly enough funds' do
    let(:exact_user) { create(:user) }
    let(:context) { authenticated_context(exact_user) }

    it 'successfully purchases the gift card' do
      fund_user_account(exact_user, 2525)
      result = execute_mutation(context)
      
      expect(result['data']['purchaseGiftCard']['status']).to eq(200)
      expect(result['data']['purchaseGiftCard']['errors'] || []).to be_empty
      expect(result['data']['purchaseGiftCard']['giftCardOrder']).to be_present
    end

    it 'leaves user with zero balance' do
      fund_user_account(exact_user, 2525)
      execute_mutation(context)
      
      new_balance = exact_user.reload.account(:primary).balance.cents
      expect(new_balance).to eq(0)
    end
  end

  context 'with large gift card amount' do
    let(:expensive_gift_card) { create(:gift_card, price: 100000) }
    let(:rich_user) { create(:user) }
    let(:variables) { { giftCardId: expensive_gift_card.id.to_s } }
    let(:context) { authenticated_context(rich_user) }

    it 'calculates correct fee for large amount' do
      fund_user_account(rich_user, 200000)
      result = execute_mutation(context)
      
      data = result['data']['purchaseGiftCard']['giftCardOrder']
      expect(data['fee']).to eq(1000)
    end

    it 'leaves user with correct balance after purchase' do
      fund_user_account(rich_user, 200000)
      initial_balance = rich_user.account(:primary).balance.cents
      
      execute_mutation(context)
      
      new_balance = rich_user.reload.account(:primary).balance.cents
      expect(new_balance).to eq(initial_balance - 101000)
    end
  end

  context 'with explicit userId parameter' do
    let(:admin_user) { create(:user) }
    let(:target_user) { create(:user) }
    let(:variables) { { giftCardId: gift_card.id.to_s, userId: target_user.id.to_s } }
    let(:context) { authenticated_context(admin_user) }

    it 'purchases gift card for the specified user' do
      fund_user_account(target_user, 10000)
      
      result = execute_mutation(context)
      
      expect(result['data']['purchaseGiftCard']['status']).to eq(200)
      expect(result['data']['purchaseGiftCard']['errors'] || []).to be_empty
      expect(result['data']['purchaseGiftCard']['giftCardOrder']['user']['id']).to eq(target_user.id.to_s)
    end

    it 'deducts balance from the specified user, not the authenticated user' do
      fund_user_account(admin_user, 10000)
      fund_user_account(target_user, 10000)
      
      admin_initial_balance = admin_user.account(:primary).balance.cents
      target_initial_balance = target_user.account(:primary).balance.cents
      
      execute_mutation(context)
      
      admin_new_balance = admin_user.reload.account(:primary).balance.cents
      target_new_balance = target_user.reload.account(:primary).balance.cents
      
      expect(admin_new_balance).to eq(admin_initial_balance)
      expect(target_new_balance).to eq(target_initial_balance - 2525)
    end

    it 'creates gift card order associated with the specified user' do
      fund_user_account(target_user, 10000)
      
      expect {
        execute_mutation(context)
      }.to change(GiftCardOrder, :count).by(1)
      
      order = GiftCardOrder.last
      expect(order.user_id).to eq(target_user.id)
    end

    context 'when specified user has insufficient funds' do
      it 'returns an error' do
        fund_user_account(admin_user, 10000)
        fund_user_account(target_user, 1000)
        
        result = execute_mutation(context)
        
        expect(result['data']['purchaseGiftCard']['status']).to eq(422)
        expect(result['data']['purchaseGiftCard']['giftCardOrder']).to be_nil
        expect(result['data']['purchaseGiftCard']['errors']).not_to be_empty
      end
    end

    context 'when specified user does not exist' do
      let(:variables) { { giftCardId: gift_card.id.to_s, userId: '999999' } }

      it 'returns an error' do
        result = execute_mutation(context)
        
        expect(result['data']['purchaseGiftCard']['status']).to eq(404)
        expect(result['data']['purchaseGiftCard']['giftCardOrder']).to be_nil
        expect(result['data']['purchaseGiftCard']['errors']).not_to be_empty
        expect(result['data']['purchaseGiftCard']['errors'].first['message']).to be_present
      end
    end
  end
end
