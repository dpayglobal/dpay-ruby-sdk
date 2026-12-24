# frozen_string_literal: true

module DPay
  # Onboarding of a seller - the fields every onboarding operation returns.
  class Onboarding
    # id: dpay account ID. ref: your own reference of the seller. channel: channel key. status: OnboardingStatus; the
    # list is open.
    attr_reader :id, :ref, :channel, :status, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @id = fields.integer_or_nil(data, "id") || 0
      @ref = fields.string(data, "ref") || ""
      @channel = fields.string(data, "channel") || ""
      @status = fields.string(data, "status") || ""
      freeze
    end
  end
end
