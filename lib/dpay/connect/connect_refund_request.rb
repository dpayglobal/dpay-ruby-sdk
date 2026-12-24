# frozen_string_literal: true

module DPay
  # Refund of an on-behalf payment, for refunds.create and refunds.preview of DPay::ConnectClient.
  class ConnectRefundRequest
    # transaction_id: RegisteredPayment#transaction_id. amount: in PLN; nil refunds everything not refunded yet.
    def self.create(transaction_id, amount = nil)
      new(transaction_id, amount)
    end

    def initialize(transaction_id, amount = nil)
      Internal::ConnectInput.pln(amount, "Refund amount") unless amount.nil?

      @transaction_id = transaction_id
      @amount = amount
      @reason = nil
      @item_refunds = []
    end

    def with_reason(reason)
      @reason = reason
      self
    end

    # Part of the refund that belongs to one item. Only for payments registered with a fee allocation
    # (ConnectFee#with_allocation); the items must add up to the refund.
    def with_item_refund(item_ref, amount)
      @item_refunds << {
        "item_ref" => item_ref,
        "amount_minor" => Internal::ConnectInput.pln(amount, "Item refund amount").minor
      }
      self
    end

    def to_h
      # @type var body: Hash[String, untyped]
      body = { "transaction_id" => @transaction_id }
      amount = @amount
      body["value"] = amount.to_decimal unless amount.nil?
      body["reason"] = @reason unless @reason.nil?
      body["item_refunds"] = @item_refunds.dup unless @item_refunds.empty?
      body
    end
  end
end
