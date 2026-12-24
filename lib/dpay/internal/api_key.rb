# frozen_string_literal: true

module DPay
  module Internal
    # Partner API key. The value is kept in a closure, so inspect, pp, to_json and YAML of a client do not show it, and
    # Marshal.dump of a client raises TypeError.
    class ApiKey
      PATTERN = /\Adp_(live|test)_[0-9A-Za-z]{36}\z/

      def initialize(value)
        valid = value.is_a?(String) && value.ascii_only? && PATTERN.match?(value)
        # Raised in a frame without the value, because error trackers record its local variables
        reject unless valid

        key = value.dup.freeze
        @value = -> { key }
        freeze
      end

      def reveal
        @value.call
      end

      private

      def reject
        raise InvalidArgumentError,
              "api_key must be a dpay Connect API key (dp_live_... or dp_test_..., 44 characters)"
      end
    end
  end
end
