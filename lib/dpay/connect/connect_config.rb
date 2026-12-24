# frozen_string_literal: true

module DPay
  class ConnectConfig
    # api_key: the key wrapped in an object that does not print it (Internal::ApiKey).
    attr_reader :api_key, :timeout, :http_client, :base_urls

    def initialize(api_key:, timeout: Config::DEFAULT_TIMEOUT, http_client: nil, base_urls: nil)
      @api_key = Internal::ApiKey.new(api_key)
      @timeout = Internal::ClientOptions.timeout(timeout)
      @http_client = Internal::ClientOptions.http_client(http_client)
      @base_urls = Internal::BaseUrls.new(base_urls || {})
      freeze
    end
  end
end
