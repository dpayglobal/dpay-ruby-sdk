# frozen_string_literal: true

module DPay
  # Result of activation.start.
  class ActivationPayment
    # redirect_url: address of the bank to open for the seller; nil in the sandbox. status: "initiated", "pending", in
    # the sandbox "simulated"; the list is open. amount: DPay::Money.
    attr_reader :redirect_url, :status, :amount, :currency, :promo_code, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      payment = fields.hash_or_nil(data, "data") || {}
      @raw = data
      @redirect_url = fields.string(payment, "redirect_url")
      @status = fields.string(payment, "status") || ""
      @amount = fields.decimal(payment, "amount")
      @currency = fields.currency(payment)
      @promo_code = fields.string(payment, "promo_code")
      @simulated = fields.boolean(payment, "simulated")
      freeze
    end

    # True in the sandbox: no payment is made and the test account becomes active at once.
    def simulated?
      @simulated
    end
  end
end
