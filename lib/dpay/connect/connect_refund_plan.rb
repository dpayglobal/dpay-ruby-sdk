# frozen_string_literal: true

module DPay
  # How a refund would be financed. Amounts in minor units (grosze, Integer); further fields are in #raw.
  class ConnectRefundPlan
    # model: "marketplace" or "isv". refund_policy: "retain", "proportional" or "item_allocated". refund_minor: amount
    # of this refund. fee_refund_*: part of the seller fee returned with this refund. seller_fee_adjustment_minor:
    # zero or negative. seller_funding_minor, operator_funding_minor: parts paid by the seller and by the partner,
    # together refund_minor. cumulative_*: refunded so far, this refund included. item_refunds: Array of
    # DPay::ConnectRefundPlanItem, empty outside the "item_allocated" policy.
    attr_reader :model, :currency, :refund_policy, :refund_minor, :fee_refund_net_minor, :fee_refund_vat_minor,
                :fee_refund_gross_minor, :fee_tax_code, :seller_fee_adjustment_minor, :seller_funding_minor,
                :operator_funding_minor, :cumulative_refunded_minor, :cumulative_fee_refunded_minor,
                :cumulative_fee_vat_refunded_minor, :item_refunds, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @model = fields.string(data, "model") || ""
      @currency = fields.currency(data)
      @refund_policy = fields.string(data, "refund_policy") || ""
      @refund_minor = minor(data, "refund_minor")
      @fee_refund_net_minor = minor(data, "fee_refund_net_minor")
      @fee_refund_vat_minor = minor(data, "fee_refund_vat_minor")
      @fee_refund_gross_minor = minor(data, "fee_refund_gross_minor")
      @fee_tax_code = fields.string(data, "fee_tax_code")
      @seller_fee_adjustment_minor = minor(data, "seller_fee_adjustment_minor")
      @seller_funding_minor = minor(data, "seller_funding_minor")
      @operator_funding_minor = minor(data, "operator_funding_minor")
      @cumulative_refunded_minor = minor(data, "cumulative_refunded_minor")
      @cumulative_fee_refunded_minor = minor(data, "cumulative_fee_refunded_minor")
      @cumulative_fee_vat_refunded_minor = minor(data, "cumulative_fee_vat_refunded_minor")
      @item_refunds = fields.models(data, "item_refunds", ConnectRefundPlanItem)
      freeze
    end

    private

    def minor(data, key)
      Internal::ObjectFields.integer_or_nil(data, key) || 0
    end
  end
end
