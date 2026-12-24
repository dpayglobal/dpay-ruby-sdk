# frozen_string_literal: true

module DPay
  # Money missing to execute a refund, in minor units (grosze, Integer). Zeros when nothing is missing.
  class ConnectRefundMissing
    attr_reader :seller_missing_minor, :operator_missing_minor, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @seller_missing_minor = fields.integer_or_nil(data, "seller_missing_minor") || 0
      @operator_missing_minor = fields.integer_or_nil(data, "operator_missing_minor") || 0
      freeze
    end
  end
end
