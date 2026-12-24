# frozen_string_literal: true

module DPay
  # Payment in a settlement of a seller. Amounts are decimal Strings in major units.
  class SettlementTransaction
    # date: "YYYY-MM-DD HH:MM:SS", Polish time.
    attr_reader :payment_id, :date, :net, :fee, :gross, :service_id, :service_name, :custom, :ipksef, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @payment_id = fields.string(data, "payment_id")
      @date = fields.string(data, "date")
      @net = fields.decimal_string(data, "net")
      @fee = fields.decimal_string(data, "fee")
      @gross = fields.decimal_string(data, "gross")
      @service_id = fields.integer_or_nil(data, "service_id")
      @service_name = fields.string(data, "service_name")
      @custom = fields.string(data, "custom")
      @ipksef = fields.string(data, "ipksef")
      freeze
    end
  end
end
