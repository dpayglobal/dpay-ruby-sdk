# frozen_string_literal: true

module DPay
  class Config
    DEFAULT_TIMEOUT = Internal::ClientOptions::DEFAULT_TIMEOUT

    attr_reader :service, :secret_hash, :timeout, :http_client, :base_urls

    def initialize(service:, secret_hash:, timeout: DEFAULT_TIMEOUT, http_client: nil, base_urls: nil)
      @service = non_empty_string(service, "service")
      @secret_hash = non_empty_string(secret_hash, "secret_hash")
      @timeout = Internal::ClientOptions.timeout(timeout)
      @http_client = Internal::ClientOptions.http_client(http_client)
      @base_urls = Internal::BaseUrls.new(base_urls || {})
      freeze
    end

    private

    def non_empty_string(value, name)
      raise InvalidArgumentError, "#{name} must be a non-empty String" unless value.is_a?(String) && !value.empty?

      value
    end
  end
end
