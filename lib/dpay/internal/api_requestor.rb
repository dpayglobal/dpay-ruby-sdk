# frozen_string_literal: true

module DPay
  module Internal
    class ApiRequestor
      attr_reader :config, :checksum

      def initialize(config, http_client)
        @config = config
        @transport = HttpTransport.new(config.base_urls, http_client)
        @checksum = ChecksumCalculator.new(config.secret_hash)
      end

      def service
        @config.service
      end

      # Your service name for a panel (/api/v1/pbl/*) request body, trimmed like the API trims it (ServerTrim).
      def panel_service
        ServerTrim.required(@config.service, "service")
      end

      # A panel (/api/v1/pbl/*) body ready to send: every string trimmed the way the API trims it before it verifies
      # the checksum (ServerTrim), then signed with the ordered-body checksum over the values as sent.
      def sign_panel_body(body)
        # @type var trimmed: Hash[String, untyped]
        trimmed = ServerTrim.trim_strings(body)
        trimmed["checksum"] = @checksum.ordered_body(trimmed)

        trimmed
      end

      # headers: extra request headers (e.g. DigitalPayments-PSP-Message-ID).
      def post_json(host, path, body, headers = {})
        @transport.decode(send_request("POST", host, path, body, headers))
      end

      def get_json(host, path)
        @transport.decode(send_request("GET", host, path, nil))
      end

      def get_text(host, path)
        send_request("GET", host, path, nil).body
      end

      def send_request(method, host, path, body, headers = {})
        @transport.send_request(method, host, path, body, headers)
      end

      # See HttpTransport#send_raw.
      def send_raw(method, host, path, body, extra_headers = {})
        @transport.send_raw(method, host, path, body, extra_headers)
      end

      def map_error(response)
        @transport.map_error(response)
      end
    end
  end
end
