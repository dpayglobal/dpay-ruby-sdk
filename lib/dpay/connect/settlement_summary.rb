# frozen_string_literal: true

module DPay
  # Totals of the whole settlement, not of the returned page. Amounts are decimal Strings in major units.
  class SettlementSummary
    attr_reader :net, :fee, :gross, :count, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @net = fields.decimal_string(data, "net")
      @fee = fields.decimal_string(data, "fee")
      @gross = fields.decimal_string(data, "gross")
      @count = fields.integer_or_nil(data, "count") || 0
      freeze
    end
  end
end
