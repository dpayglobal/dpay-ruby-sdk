# frozen_string_literal: true

module DPay
  # Settlement of a seller. Amounts are decimal Strings in major units, e.g. "120.00".
  class Settlement
    # state: PayoutState (0 waiting, 1 processed, -1 failure). created_at: "YYYY-MM-DD HH:MM:SS", Polish time.
    # exported_at: when the transfer was sent to the bank; nil until then. type: "standard", "direct" or "paysafecard";
    # only in merchants.settlement, nil on the list.
    attr_reader :id, :state, :net, :fee, :gross, :currency, :created_at, :exported_at, :type, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @id = fields.integer_or_nil(data, "id") || 0
      @state = fields.integer_or_nil(data, "state") || PayoutState::WAITING
      @net = fields.decimal_string(data, "net")
      @fee = fields.decimal_string(data, "fee")
      @gross = fields.decimal_string(data, "gross")
      @currency = fields.currency(data)
      @created_at = fields.string(data, "created_at")
      @exported_at = fields.string(data, "exported_at")
      @type = fields.string(data, "type")
      declined = fields.integer_or_nil(data, "declined")
      @declined = declined.nil? ? nil : declined == 1
      freeze
    end

    # Only in merchants.settlement; nil on the list.
    def declined?
      @declined
    end
  end
end
