# frozen_string_literal: true

module DPay
  # Ledger row of a seller. For a seller you onboarded the list also holds refunds, captures and balance charges: their
  # payment_id has a prefix (e.g. "ZWROT-", "CAPTURE-", "CHARGE-") and the value can be negative, so summing the values
  # gives net movements, not sales. A refund of a Connect payment adds no row, it only raises refunded_amount_minor.
  class MerchantTransaction
    # Expired or cancelled.
    STATUS_CANCELED = -1
    STATUS_CREATED = 0
    STATUS_PAID = 1
    STATUS_PROCESSING = 2
    STATUS_CAPTURED = 3

    # payment_id: UUID of a payment, or a prefixed ID of another row. value: decimal String in major units, e.g.
    # "149.00"; the API does not report the currency. status: one of the STATUS_* constants (Integer). payment_method:
    # free text; "0" when no method was chosen. refunded_amount_minor: refunded amount in minor units (grosze, Integer),
    # unlike value. created_at, paid_at: "YYYY-MM-DD HH:MM:SS", Polish time.
    attr_reader :payment_id, :value, :status, :payment_method, :refunded_amount_minor, :created_at, :paid_at, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @payment_id = fields.string(data, "payment_id") || ""
      @value = fields.decimal_string(data, "value")
      @status = fields.integer_or_nil(data, "status") || STATUS_CREATED
      @payment_method = fields.string(data, "payment_method") || ""
      @refunded_amount_minor = fields.integer_or_nil(data, "refunded_amount") || 0
      @created_at = fields.string(data, "created_at")
      @paid_at = fields.string(data, "paid_at")
      freeze
    end
  end
end
