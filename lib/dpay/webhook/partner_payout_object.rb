# frozen_string_literal: true

module DPay
  # The "partner_payout" object of partner_payout.* events: a payout of the partner itself, without merchant_ref.
  class PartnerPayoutObject
    STATUS_PENDING = "pending"
    STATUS_PAID = "paid"
    STATUS_DECLINED = "declined"

    # amount: DPay::Money.
    attr_reader :id, :status, :currency, :amount, :paid_at, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @id = fields.string(data, "id") || ""
      @status = fields.string(data, "status")
      @currency = fields.currency(data)
      @amount = fields.money(data, "amount", @currency)
      @paid_at = fields.string(data, "paid_at")
      freeze
    end
  end
end
