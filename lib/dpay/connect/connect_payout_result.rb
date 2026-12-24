# frozen_string_literal: true

module DPay
  # Result of payouts.create of DPay::ConnectClient. The API has two answers, depending on the terms of the seller's
  # channel:
  # - with a payout object: payout is set, and a failed payout is a result too, not an exception - check failed?;
  # - without it: status is "queued" or "in_progress", with message and (when queued) available.
  class ConnectPayoutResult
    # status: "success", "pending", "error", "queued" or "in_progress"; the list is open - for a payout object see its
    # own status. payout: DPay::ConnectPayout or nil. available: balance ordered for payout (DPay::MerchantBalance),
    # only in the answer without a payout object.
    attr_reader :status, :payout, :available, :message, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @status = fields.string(data, "status") || ""
      @payout = fields.model_or_nil(data, "payout", ConnectPayout)
      @available = fields.model_or_nil(data, "available", MerchantBalance)
      @message = fields.string(data, "message")
      @simulated = fields.boolean(data, "simulated")
      freeze
    end

    # Sandbox answer without a payout object: no transfer is made.
    def simulated?
      @simulated
    end

    def succeeded?
      @payout&.status == ConnectPayout::STATUS_SUCCEEDED
    end

    def failed?
      @payout&.status == ConnectPayout::STATUS_FAILED
    end

    def final?
      succeeded? || failed?
    end

    # Accepted, the outcome is not known yet - also for a status this SDK version does not know.
    def pending?
      !final?
    end
  end
end
