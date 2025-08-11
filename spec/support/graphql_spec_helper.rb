module GraphQLSpecHelper
  def authenticated_context(user)
    { current_user: user }
  end

  def fund_user_account(user, amount_in_cents)
    funding_account = DoubleEntry::Account.account(:test_funding, currency: Dollar)
    primary_account = user.account(:primary)

    DoubleEntry.transfer(
      Money.new(amount_in_cents, Dollar),
      from: funding_account,
      to: primary_account,
      code: :test_funding
    )
  end
end
