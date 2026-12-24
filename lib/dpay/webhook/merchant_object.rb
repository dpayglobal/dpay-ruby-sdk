# frozen_string_literal: true

module DPay
  # The "merchant" object of merchant.updated events (dpay Connect partner).
  class MerchantObject
    # id: your reference of the seller, equal to WebhookEvent#merchant_ref. status: OnboardingStatus; the list is open.
    # channel: channel key.
    attr_reader :id, :status, :channel, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @id = fields.string(data, "id") || ""
      @status = fields.string(data, "status")
      @channel = fields.string(data, "channel")
      freeze
    end
  end
end
