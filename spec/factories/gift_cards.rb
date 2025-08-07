FactoryBot.define do
  factory :gift_card do
    sequence(:name) { |n| "#{Faker::Company.name} Gift Card #{n}" }
    sequence(:slug) { |n| "#{Faker::Company.name.parameterize}-gift-card-#{n}" }
    price { [1000, 2500, 5000, 10000].sample } # amount is in cents

    trait :apple do
      name { "Apple Gift Card" }
      slug { "apple-gift-card" }
      price { 10000 }
    end

    trait :amazon do
      name { "Amazon Gift Card" }
      slug { "amazon-gift-card" }
      price { 2500 }
    end

    trait :low_price do
      price { 500 }
    end

    trait :high_price do
      price { 25000 }
    end
  end
end
