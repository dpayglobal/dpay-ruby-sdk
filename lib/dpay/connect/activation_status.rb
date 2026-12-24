# frozen_string_literal: true

module DPay
  # Result of activation.status.
  class ActivationStatus
    # status: "initiated", "pending", "done"; nil when there is no current attempt (also after a rejected or cancelled
    # one). amount: price after the discount, base_amount: without it (DPay::Money). sender_account_match: whether the
    # payment came from the declared account (true or false); nil when not known. owner_result: "pending", "match",
    # "manual", "reject", "failed" or nil; the list is open. suggested_variant: "retail" or "company".
    attr_reader :status, :amount, :base_amount, :promo_code, :currency, :sender_account_match, :owner_result,
                :bank_id, :suggested_variant, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      activation = fields.hash_or_nil(data, "data") || {}
      @raw = data
      @status = fields.string(activation, "status")
      @paid = fields.boolean(activation, "paid")
      @amount = fields.decimal(activation, "amount")
      @base_amount = fields.decimal(activation, "base_amount")
      @promo_code = fields.string(activation, "promo_code")
      @promo_applied = fields.boolean(activation, "promo_applied")
      @currency = fields.currency(activation)
      @sender_account_match = fields.boolean_or_nil(activation, "sender_account_match")
      @owner_result = fields.string(activation, "owner_result")
      @owner_confirmed = fields.boolean(activation, "owner_confirmed")
      @activated = fields.boolean(activation, "activated")
      @bank_id = fields.string(activation, "bank_id")
      @suggested_variant = fields.string(activation, "suggested_variant")
      freeze
    end

    def paid?
      @paid
    end

    def promo_applied?
      @promo_applied
    end

    def owner_confirmed?
      @owner_confirmed
    end

    def activated?
      @activated
    end
  end
end
