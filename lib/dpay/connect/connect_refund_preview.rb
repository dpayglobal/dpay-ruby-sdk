# frozen_string_literal: true

module DPay
  # Result of refunds.preview of DPay::ConnectClient. Nothing is ordered or reserved.
  class ConnectRefundPreview
    # reason: why the refund cannot be ordered now, e.g. "REFUND_IN_PROGRESS"; the list is open. funding_status:
    # "sufficient", or "pending_funding" when the refund would wait for money - see missing
    # (DPay::ConnectRefundMissing). plan: DPay::ConnectRefundPlan; nil when can_request? is false. refund_id,
    # refund_status: the refund already in progress.
    attr_reader :reason, :funding_status, :missing, :plan, :refund_id, :refund_status, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      preview = fields.hash_or_nil(data, "preview") || {}
      @raw = data
      @can_request = fields.boolean(preview, "can_request")
      @reason = fields.string(preview, "reason")
      @funding_status = fields.string(preview, "funding_status")
      @missing = fields.model_or_nil(preview, "missing", ConnectRefundMissing)
      @plan = fields.model_or_nil(preview, "plan", ConnectRefundPlan)
      @refund_id = fields.string(preview, "refund_id")
      @refund_status = fields.string(preview, "status")
      freeze
    end

    def can_request?
      @can_request
    end
  end
end
