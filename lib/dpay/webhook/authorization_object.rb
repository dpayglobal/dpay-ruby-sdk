# frozen_string_literal: true

module DPay
  # The "authorization" object of authorization.revoked events (dpay Connect partner): the seller withdrew all consents.
  # It has no ID.
  class AuthorizationObject
    STATUS_REVOKED = "revoked"

    attr_reader :status, :revoked_at, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @status = fields.string(data, "status")
      @revoked_at = fields.string(data, "revoked_at")
      freeze
    end
  end
end
