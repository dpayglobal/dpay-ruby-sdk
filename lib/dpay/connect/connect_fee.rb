# frozen_string_literal: true

module DPay
  # Partner fee of one on-behalf payment - RegisterPaymentRequest#with_connect_fee. Amounts in PLN.
  class ConnectFee
    # amount: gross fee charged to the seller instead of the agreed rate; nil keeps the agreed rate.
    def self.create(amount = nil)
      new(amount)
    end

    def initialize(amount = nil)
      @amount = amount.nil? ? nil : Internal::ConnectInput.pln(amount, "Connect fee amount")
      @allocation = []
    end

    # Splits the payment and the fee between items of the order. Needed when your terms refund the fee per item; the
    # paid amounts must add up to the payment and the fees to the gross fee. item_ref: your reference of the item,
    # unique in the payment.
    def with_allocation(item_ref, paid_amount, fee_gross)
      @allocation << {
        "item_ref" => item_ref,
        "paid_amount_minor" => Internal::ConnectInput.pln(paid_amount, "Allocated amount").minor,
        "fee_gross_minor" => Internal::ConnectInput.pln(fee_gross, "Allocated fee").minor
      }
      self
    end

    # Empty when neither the amount nor the allocation is set.
    def to_h
      # @type var data: Hash[String, untyped]
      data = {}
      amount = @amount
      data["fee_amount_minor"] = amount.minor unless amount.nil?
      data["fee_allocation"] = @allocation.dup unless @allocation.empty?
      data
    end
  end
end
