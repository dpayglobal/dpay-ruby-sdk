# frozen_string_literal: true

module DPay
  # Seller on the merchants.list page.
  class Merchant
    # ref: nil for a seller without your reference - such a seller cannot be used in other operations. status:
    # OnboardingStatus; the list is open.
    attr_reader :ref, :channel, :status, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @ref = fields.string(data, "ref")
      @channel = fields.string(data, "channel")
      @status = fields.string(data, "status") || ""
      freeze
    end
  end
end
