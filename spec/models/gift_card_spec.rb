require 'rails_helper'

RSpec.describe GiftCard, type: :model do
  describe 'validations' do
    subject { build(:gift_card) }

    it { should validate_presence_of(:slug) }
    it { should validate_uniqueness_of(:slug) }
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:price) }
    it { should validate_numericality_of(:price).is_greater_than(0) }
  end

  describe 'associations' do
    it { should have_many(:gift_card_orders).dependent(:restrict_with_error) }
  end

  describe '#price_in_dollars' do
    it 'converts cents to dollars' do
      gift_card = build(:gift_card, price: 2500)
      expect(gift_card.price_in_dollars).to eq(25.0)
    end

    it 'handles zero price' do
      gift_card = build(:gift_card, price: 0)
      expect(gift_card.price_in_dollars).to eq(0.0)
    end

    it 'handles large amounts' do
      gift_card = build(:gift_card, price: 1000000)
      expect(gift_card.price_in_dollars).to eq(10000.0)
    end

    it 'maintains precision for amounts with cents' do
      gift_card = build(:gift_card, price: 1999)
      expect(gift_card.price_in_dollars).to eq(19.99)
    end
  end

  describe 'factory' do
    it 'creates a valid gift card' do
      gift_card = build(:gift_card)
      expect(gift_card).to be_valid
    end

    it 'creates gift cards with unique slugs' do
      gift_card1 = create(:gift_card)
      gift_card2 = build(:gift_card, slug: gift_card1.slug)
      expect(gift_card2).not_to be_valid
      expect(gift_card2.errors[:slug]).to include('has already been taken')
    end
  end
end
