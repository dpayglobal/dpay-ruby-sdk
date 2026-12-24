# frozen_string_literal: true

module DPay
  # Item of a refund plan (only with the "item_allocated" policy). Amounts in minor units (grosze, Integer).
  class ConnectRefundPlanItem
    attr_reader :item_ref, :amount_minor, :fee_refund_gross_minor, :fee_refund_vat_minor, :fee_refund_net_minor,
                :cumulative_refunded_minor, :cumulative_fee_refunded_minor, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @item_ref = fields.string(data, "item_ref") || ""
      @amount_minor = fields.integer_or_nil(data, "amount_minor") || 0
      @fee_refund_gross_minor = fields.integer_or_nil(data, "fee_refund_gross_minor") || 0
      @fee_refund_vat_minor = fields.integer_or_nil(data, "fee_refund_vat_minor") || 0
      @fee_refund_net_minor = fields.integer_or_nil(data, "fee_refund_net_minor") || 0
      @cumulative_refunded_minor = fields.integer_or_nil(data, "cumulative_refunded_minor") || 0
      @cumulative_fee_refunded_minor = fields.integer_or_nil(data, "cumulative_fee_refunded_minor") || 0
      freeze
    end
  end
end
