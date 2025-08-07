require 'rails_helper'

RSpec.describe GiftCardOrder, type: :model do
  describe 'associations' do
    it { should belong_to(:user) }
    it { should belong_to(:gift_card) }
  end

  describe 'validations' do
    it { should validate_presence_of(:status) }
    it { should validate_presence_of(:fee) }
    it { should validate_numericality_of(:fee).is_greater_than_or_equal_to(0) }
  end

  describe 'enums' do
    it 'defines status enum with string values' do
      expect(GiftCardOrder.statuses).to eq({
        'pending' => 'pending',
        'completed' => 'completed',
        'failed' => 'failed'
      })
    end
  end

  describe '#calculate_fee' do
    let(:gift_card) { create(:gift_card, price: 10000) }
    let(:gift_card_order) { build(:gift_card_order, gift_card: gift_card) }

    it 'calculates 1% fee of gift card price' do
      expect(gift_card_order.calculate_fee).to eq(100)
    end

    it 'rounds down for fractional cents' do
      gift_card.update(price: 1999)
      expect(gift_card_order.calculate_fee).to eq(19)
    end

    it 'handles zero price' do
      gift_card.update(price: 0)
      expect(gift_card_order.calculate_fee).to eq(0)
    end

    it 'handles large amounts' do
      gift_card.update(price: 1000000)
      expect(gift_card_order.calculate_fee).to eq(10000)
    end
  end

  describe 'factory' do
    it 'creates a valid gift card order' do
      gift_card_order = build(:gift_card_order)
      expect(gift_card_order).to be_valid
    end

    it 'sets default status to pending' do
      gift_card_order = build(:gift_card_order)
      expect(gift_card_order.status).to eq('pending')
    end

    it 'calculates fee based on gift card price' do
      gift_card = create(:gift_card, price: 5000)
      gift_card_order = build(:gift_card_order, gift_card: gift_card)
      expect(gift_card_order.fee).to eq(50)
    end
  end
end
