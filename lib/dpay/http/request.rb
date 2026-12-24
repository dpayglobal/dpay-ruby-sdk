# frozen_string_literal: true

module DPay
  module HTTP
    class Request
      MASK = "***"

      attr_reader :method, :url, :body

      # "Authorization" (the partner key of dpay Connect) is kept in a closure, so inspect, pp, to_json and YAML of a
      # request show "***" instead, and Marshal.dump of such a request raises TypeError.
      def initialize(method, url, headers = {}, body = nil)
        @method = method
        @url = url
        real = headers.freeze
        if real.any? { |name, _| authorization?(name) }
          @headers = real.to_h { |name, value| [name, authorization?(name) ? MASK : value] }.freeze
          @reveal_headers = -> { real }
        else
          @headers = real
        end
        @body = body
        freeze
      end

      # Headers to send, "Authorization" included.
      def headers
        reveal = @reveal_headers
        reveal.nil? ? @headers : reveal.call
      end

      private

      def authorization?(name)
        name.to_s.casecmp?("authorization")
      end
    end
  end
end
