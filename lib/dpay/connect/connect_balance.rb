# frozen_string_literal: true

module DPay
  # Balance from on-behalf payments of a seller, separately for live and sandbox.
  class ConnectBalance
    # live, sandbox: DPay::ConnectBalanceAmounts or nil.
    attr_reader :status, :currency, :live, :sandbox, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @status = fields.string(data, "status") || ""
      @currency = fields.currency(data)
      @live = fields.model_or_nil(data, "live", ConnectBalanceAmounts)
      @sandbox = fields.model_or_nil(data, "sandbox", ConnectBalanceAmounts)
      freeze
    end
  end
end
