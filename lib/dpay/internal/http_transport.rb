# frozen_string_literal: true

module DPay
  module Internal
    # JSON over HTTP shared by the merchant client (ApiRequestor) and the Connect client (ConnectRequestor): SDK
    # headers, body encoding, response decoding and error mapping.
    class HttpTransport
      USER_AGENT = "dpay-ruby-sdk/#{VERSION} ruby/#{RUBY_VERSION}".freeze
      HEADER_NAME = /\A[A-Za-z0-9-]+\z/
      HEADER_VALUE_FORBIDDEN = /[\x00-\x1F\x7F]/

      # The API answered with a body the SDK cannot use.
      def self.unexpected(message, response)
        ApiServerError.new(message, response.status, nil, {}, response.body)
      end

      # api_key: ApiKey sent as a bearer token; nil in the merchant client. The header is added here, in the last step,
      # so that the key is never a local variable or an argument of a frame an error tracker records.
      def initialize(base_urls, http_client, api_key = nil)
        @base_urls = base_urls
        @http_client = http_client
        @api_key = api_key
      end

      def send_request(method, host, path, body, headers = {})
        response = send_raw(method, host, path, body, headers)
        raise map_error(response) if response.status >= 400

        response
      end

      # extra_headers are sent after the SDK headers; names must match ^[A-Za-z0-9-]+$ and values must not contain
      # control characters (no header injection) - otherwise InvalidArgumentError and nothing is sent.
      def send_raw(method, host, path, body, extra_headers = {})
        # @type var headers: Hash[String, String]
        headers = { "Accept" => "application/json", "User-Agent" => USER_AGENT }
        extra_headers.each do |name, value|
          unless name.is_a?(String) && HEADER_NAME.match?(name) &&
                 value.is_a?(String) && !HEADER_VALUE_FORBIDDEN.match?(value)
            raise InvalidArgumentError, %(Invalid request header "#{name}")
          end

          headers[name] = value
        end
        encoded = nil

        unless body.nil?
          headers["Content-Type"] = "application/json"
          encoded = PHP.json_encode(body)
        end

        @http_client.request(HTTP::Request.new(method, @base_urls.resolve(host) + path, authorize(headers), encoded))
      end

      def map_error(response)
        ErrorMapper.map(response)
      end

      def decode(response)
        decoded = response.decode_json
        return decoded unless decoded.nil?

        raise self.class.unexpected("Invalid JSON in API response", response)
      end

      private

      def authorize(headers)
        api_key = @api_key
        api_key.nil? ? headers : headers.merge("Authorization" => "Bearer #{api_key.reveal}")
      end
    end
  end
end
