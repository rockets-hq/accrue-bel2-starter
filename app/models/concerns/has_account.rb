module HasAccount
  def account(account_type, currency = Dollar)

    if [:primary, :outgoing].include?(account_type)
      DoubleEntry::Account.account(account_type, scope: self, currency: currency)
    else
      DoubleEntry::Account.account(account_type, currency: currency)
    end

  end
end
