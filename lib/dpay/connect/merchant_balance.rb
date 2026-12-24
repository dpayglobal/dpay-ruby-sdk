# frozen_string_literal: true

module DPay
  # Balance of a seller (DPay::Money). Amounts may be zero or negative.
  class MerchantBalance
    attr_reader :transfer, :paysafecard, :total, :currency, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @transfer = fields.decimal(data, "transfer")
      @paysafecard = fields.decimal(data, "paysafecard")
      @total = fields.decimal(data, "total")
      @currency = fields.currency(data)
      freeze
    end
  end
end
