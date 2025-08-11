require 'rails_helper'

RSpec.describe 'giftCards query' do
  let!(:gift_cards) do
    [
      create(:gift_card, name: 'Amazon Gift Card', slug: 'amazon-gift-card', price: 2500),
      create(:gift_card, name: 'Apple Gift Card', slug: 'apple-gift-card', price: 5000),
      create(:gift_card, name: 'Target Gift Card', slug: 'walmart-gift-card', price: 10000)
    ]
  end

  let(:query) do
    <<~GQL
      query {
        giftCards {
          id
          slug
          name
          price
          priceInDollars
        }
      }
    GQL
  end

  let(:context) { {} }

  def execute_query
    AccrueSchema.execute(query, context: context)
  end

  it 'returns all gift cards' do
    result = execute_query
    
    expect(result['errors']).to be_nil
    expect(result['data']['giftCards']).to be_an(Array)
    expect(result['data']['giftCards'].size).to eq(3)
  end

  it 'returns gift cards with correct fields' do
    result = execute_query
    
    gift_card_data = result['data']['giftCards'].first
    expect(gift_card_data).to have_key('id')
    expect(gift_card_data).to have_key('slug')
    expect(gift_card_data).to have_key('name')
    expect(gift_card_data).to have_key('price')
    expect(gift_card_data).to have_key('priceInDollars')
  end

  it 'returns correct gift card data' do
    result = execute_query
    
    amazon_card = result['data']['giftCards'].find { |gc| gc['slug'] == 'amazon-gift-card' }
    expect(amazon_card['name']).to eq('Amazon Gift Card')
    expect(amazon_card['price']).to eq(2500)
    expect(amazon_card['priceInDollars']).to eq(25.0)
  end

  context 'when no gift cards exist' do
    before { GiftCard.destroy_all }

    it 'returns an empty array' do
      result = execute_query
      
      expect(result['errors']).to be_nil
      expect(result['data']['giftCards']).to eq([])
    end
  end
end
