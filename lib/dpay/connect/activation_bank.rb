# frozen_string_literal: true

module DPay
  # Bank available for the activation payment or the account ownership check.
  class ActivationBank
    # bank_id: pass it to activation.start or activation.verify_owner.
    attr_reader :bank_id, :bank_name, :logo, :country, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @bank_id = fields.string(data, "bank_id") || ""
      @bank_name = fields.string(data, "bank_name") || ""
      @logo = fields.string(data, "logo")
      @country = fields.string(data, "country")
      @supports_sender_account = fields.boolean(data, "supports_sender_account")
      @supports_sole_trader_on_retail = fields.boolean(data, "supports_sole_trader_on_retail")
      @supports_retail = fields.boolean(data, "supports_retail")
      @supports_company = fields.boolean(data, "supports_company")
      freeze
    end

    def supports_sender_account?
      @supports_sender_account
    end

    def supports_sole_trader_on_retail?
      @supports_sole_trader_on_retail
    end

    def supports_retail?
      @supports_retail
    end

    def supports_company?
      @supports_company
    end
  end
end
