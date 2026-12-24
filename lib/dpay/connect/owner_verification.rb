# frozen_string_literal: true

module DPay
  # Result of activation.verify_owner.
  class OwnerVerification
    # redirect_url: address of the bank to open for the seller.
    attr_reader :redirect_url, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @redirect_url = fields.string(fields.hash_or_nil(data, "data") || {}, "redirect_url")
      freeze
    end
  end
end
