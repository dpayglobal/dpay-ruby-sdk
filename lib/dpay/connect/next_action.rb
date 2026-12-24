# frozen_string_literal: true

module DPay
  # What the seller has to do next.
  class NextAction
    TYPE_CONTINUE_ONBOARDING = "continue_onboarding"
    TYPE_SIGN_CONNECT_SELLER_AGREEMENT = "sign_connect_seller_agreement"
    TYPE_AWAIT_CONNECT_ACTIVATION = "await_connect_activation"

    # type: one of the TYPE_* constants; the list is open. status: onboarding status, or a status of its own for the
    # other types. url: address to open for the seller; a secret link, do not log it; nil when there is nothing to
    # open. expires_at: ISO 8601, nil when the address does not expire or there is none.
    attr_reader :type, :status, :url, :expires_at, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @type = fields.string(data, "type") || ""
      @status = fields.string(data, "status") || ""
      @url = fields.string(data, "url")
      @embeddable = fields.boolean(data, "embeddable")
      @expires_at = fields.string(data, "expires_at")
      freeze
    end

    # Whether the address may be opened in an iframe on your registered domain.
    def embeddable?
      @embeddable
    end
  end
end
