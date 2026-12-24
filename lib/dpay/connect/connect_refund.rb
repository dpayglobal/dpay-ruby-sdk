# frozen_string_literal: true

module DPay
  # Result of refunds.create of DPay::ConnectClient. A failed refund is a result too, not an exception: check failed?.
  # While pending?, repeat the identical request with the same key to refresh the status, or wait for the
  # refund.succeeded / refund.failed event.
  class ConnectRefund
    STATUS_SUCCEEDED = "succeeded"
    STATUS_FAILED = "failed"
    STATUS_PENDING_FUNDING = "pending_funding"
    STATUS_SUBMITTED = "submitted"
    STATUS_PENDING_RECONCILIATION = "pending_reconciliation"
    STATUS_RESERVED = "reserved"

    # id: equal to the refund ID in refund.* events. status: one of the STATUS_* constants; the list is open. missing:
    # what is missing while the status is "pending_funding" (DPay::ConnectRefundMissing or nil).
    attr_reader :id, :status, :missing, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      refund = fields.hash_or_nil(data, "refund") || {}
      @raw = data
      @id = fields.string(refund, "id") || ""
      @status = fields.string(refund, "status") || ""
      @missing = fields.model_or_nil(refund, "missing", ConnectRefundMissing)
      freeze
    end

    def succeeded?
      @status == STATUS_SUCCEEDED
    end

    def failed?
      @status == STATUS_FAILED
    end

    def final?
      succeeded? || failed?
    end

    # The outcome is not known yet - also for a status this SDK version does not know.
    def pending?
      !final?
    end
  end
end
