# frozen_string_literal: true

module DPay
  # Amounts of the Connect ledger in minor units (grosze, Integer).
  class ConnectBalanceAmounts
    attr_reader :currency, :pending_minor, :available_minor, :delayed_minor, :reserved_minor, :refund_reserved_minor,
                :payout_reserved_minor, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @currency = fields.currency(data)
      @pending_minor = fields.integer_or_nil(data, "pending_minor") || 0
      @available_minor = fields.integer_or_nil(data, "available_minor") || 0
      @delayed_minor = fields.integer_or_nil(data, "delayed_minor") || 0
      @reserved_minor = fields.integer_or_nil(data, "reserved_minor") || 0
      @refund_reserved_minor = fields.integer_or_nil(data, "refund_reserved_minor") || 0
      @payout_reserved_minor = fields.integer_or_nil(data, "payout_reserved_minor") || 0
      @simulated = fields.boolean(data, "is_simulated")
      freeze
    end

    def simulated?
      @simulated
    end
  end
end
