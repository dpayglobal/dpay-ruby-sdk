# frozen_string_literal: true

module DPay
  module Internal
    # Options common to DPay::Client and DPay::ConnectClient: timeout, http_client, base_urls.
    module ClientOptions
      DEFAULT_TIMEOUT = 30

      module_function

      def timeout(value)
        raise InvalidArgumentError, "timeout must be an Integer >= 1" unless value.is_a?(Integer) && value >= 1

        value
      end

      def http_client(value)
        return nil if value.nil?
        raise InvalidArgumentError, "http_client must respond to #request" unless value.respond_to?(:request)

        value
      end
    end
  end
end
