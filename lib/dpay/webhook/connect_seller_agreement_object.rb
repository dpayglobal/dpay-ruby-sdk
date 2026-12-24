# frozen_string_literal: true

module DPay
  # The "connect_seller_agreement" object of connect.seller_agreement.accepted events (dpay Connect partner).
  class ConnectSellerAgreementObject
    STATUS_ACCEPTED = "accepted"

    # channel: channel key; may be an empty String.
    attr_reader :id, :status, :channel, :accepted_at, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @id = fields.string(data, "id") || ""
      @status = fields.string(data, "status")
      @channel = fields.string(data, "channel")
      @accepted_at = fields.string(data, "accepted_at")
      freeze
    end
  end
end
