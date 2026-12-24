# frozen_string_literal: true

module DPay
  module Internal
    # Requests of the Connect client: the partner key in "Authorization", no service and no checksum, strings sent as
    # given.
    class ConnectRequestor
      PARTNER_API = "/api/partner/v1"

      def initialize(transport)
        @transport = transport
      end

      # query: nil values are left out.
      def get(path, query = {})
        pairs = query.compact.map { |name, value| "#{name}=#{PHP.raw_url_encode(value)}" }

        partner("GET", pairs.empty? ? path : "#{path}?#{pairs.join("&")}", nil)
      end

      def post(path, body = {})
        partner("POST", path, body)
      end

      def patch(path, body)
        partner("PATCH", path, body)
      end

      def delete(path)
        partner("DELETE", path, nil)
      end

      # Partner API request whose error statuses the caller interprets.
      def partner_raw(method, path, body, headers = {})
        send_raw(method, BaseUrls::PANEL, PARTNER_API + path, body, headers)
      end

      def send_raw(method, host, path, body, headers = {})
        @transport.send_raw(method, host, path, body, headers)
      end

      def map_error(response)
        @transport.map_error(response)
      end

      # The JSON object of a successful response; every Connect operation answers with an object.
      def decode_object(response)
        data = @transport.decode(response)
        return data if data.is_a?(Hash)

        raise HttpTransport.unexpected("Unexpected API response", response)
      end

      private

      def partner(method, path, body)
        response = partner_raw(method, path, body)
        raise map_error(response) if response.status >= 400

        decode_object(response)
      end
    end
  end
end
