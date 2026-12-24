# frozen_string_literal: true

module DPay
  # Payout ordered with an idempotency key.
  class ConnectPayout
    STATUS_SUCCEEDED = "succeeded"
    STATUS_SUBMITTED = "submitted"
    STATUS_PENDING_RECONCILIATION = "pending_reconciliation"
    STATUS_FAILED = "failed"

    # status: one of the STATUS_* constants; the list is open. amount: decimal String in major units, e.g. "90.00".
    # account: masked account number of the seller.
    attr_reader :id, :status, :amount, :currency, :account, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @id = fields.string(data, "id") || ""
      @status = fields.string(data, "status") || ""
      @amount = fields.decimal_string(data, "amount")
      @currency = fields.currency(data)
      @account = fields.string(data, "account")
      freeze
    end
  end
end
