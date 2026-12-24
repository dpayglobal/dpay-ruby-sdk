# frozen_string_literal: true

module DPay
  # Result of merchants.settlement: header, totals and one page of payments.
  class SettlementDetails
    # settlement: DPay::Settlement. summary: DPay::SettlementSummary. transactions: Array of
    # DPay::SettlementTransaction, empty on a page past the end. meta: DPay::PageMeta; the next page exists when
    # meta.has_more?.
    attr_reader :settlement, :summary, :transactions, :meta, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @settlement = Settlement.from_api(fields.hash_or_nil(data, "settlement") || {})
      @summary = SettlementSummary.from_api(fields.hash_or_nil(data, "summary") || {})
      @transactions = fields.models(data, "transactions", SettlementTransaction)
      @meta = PageMeta.from_api(fields.hash_or_nil(data, "meta") || {})
      freeze
    end
  end
end
