# frozen_string_literal: true

module DPay
  # Address of the seller account view to embed in an iframe on your registered domain.
  class AccountFrame
    # embed_url: contains a secret token and works for a short time; every call returns a new one - do not store it.
    # expires_at: ISO 8601.
    attr_reader :embed_url, :expires_at, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @embed_url = fields.string(data, "embed_url") || ""
      @expires_at = fields.string(data, "expires_at") || ""
      freeze
    end
  end
end
