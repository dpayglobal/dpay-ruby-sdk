# frozen_string_literal: true

module DPay
  # The "reverification" object of reverification.submitted events (dpay Connect partner).
  class ReverificationObject
    STATUS_SUBMITTED = "submitted"

    attr_reader :id, :status, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @id = fields.string(data, "id") || ""
      @status = fields.string(data, "status")
      freeze
    end
  end
end
