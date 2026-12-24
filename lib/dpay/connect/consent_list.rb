# frozen_string_literal: true

module DPay
  # Consents for new sellers, required ones first.
  class ConsentList
    # audience: "business" or "creators". items: Array of DPay::Consent.
    attr_reader :locale, :audience, :items, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @locale = fields.string(data, "locale")
      @audience = fields.string(data, "audience")
      @items = fields.models(data, "data", Consent)
      freeze
    end
  end
end
