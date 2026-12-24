# frozen_string_literal: true

module DPay
  # Result of merchants.get.
  class MerchantDetails < Merchant
    # balance: DPay::MerchantBalance; nil for a seller who already had a dpay account and was linked to you - see
    # connect_balance. balance_status: "connect_accounting_not_ready" when balance is nil for a linked seller.
    # connect_balance: DPay::ConnectBalance; nil when the channel has no Connect commercial terms.
    attr_reader :balance, :balance_status, :connect_balance

    def initialize(data)
      fields = Internal::ObjectFields
      @balance = fields.model_or_nil(data, "balance", MerchantBalance)
      @balance_status = fields.string(data, "balance_status")
      @connect_balance = fields.model_or_nil(data, "connect_balance", ConnectBalance)
      super
    end
  end
end
