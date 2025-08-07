FactoryBot.define do
  factory :user do
    username { Faker::Internet.username }
    password { "password" }

    factory :user_with_balance do
      transient do
        balance { 10000 }
      end

      after(:create) do |user, evaluator|
        funding_account = DoubleEntry::Account.account(:test_funding, currency: Dollar)
        user_primary = user.account(AccountType::User::PRIMARY)

        DoubleEntry.transfer(
          Money.new(evaluator.balance, Dollar),
          from: funding_account,
          to: user_primary,
          code: :test_funding
        ) if evaluator.balance > 0
      rescue DoubleEntry::TransferNotAllowed
        Rails.logger.warn "Test funding transfer not configured - user created without balance"
      end
    end
  end
end
