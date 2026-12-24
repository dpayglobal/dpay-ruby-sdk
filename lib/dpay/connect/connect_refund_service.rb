# frozen_string_literal: true

module DPay
  # Refunds of payments registered on behalf of a seller. As of this version the API executes them only in the sandbox;
  # for a live payment it answers with InvalidRequestError and the error_code "CONNECT_LIVE_REFUND_NOT_READY".
  class ConnectRefundService
    PATH = "/api/v1/pbl/refund"
    PREVIEW_PATH = "/api/v1/pbl/check-refund-availability"

    def initialize(api)
      @api = api
    end

    # Orders a refund (DPay::ConnectRefundRequest), or returns the current state of the one ordered with this key.
    #
    # A failed refund is returned, not raised - check ConnectRefund#failed?. While it is pending, after a network error
    # (TransportError) and after a 5xx repeat the call with the same key and the same request. A changed amount or
    # reason under the same key is a conflict ("REFUND_IDEMPOTENCY_CONFLICT"), and leaving the amount out is not the
    # same as giving the full amount. The SDK never repeats a request on its own.
    #
    # idempotency_key: 1-100 characters: letters, digits, "_", ".", ":", "-"; unique across all your sellers.
    def create(ref, request, idempotency_key:)
      headers = {
        "On-Behalf-Of" => Internal::ConnectInput.ref(ref),
        "Idempotency-Key" => Internal::ConnectInput.operation_key(idempotency_key)
      }
      response = @api.send_raw("POST", Internal::BaseUrls::PANEL, PATH, request.to_h, headers)
      status = response.status
      data = response.decode_json

      # The outcome of a refund, also a failed one (409), has an object under "refund"; an error has false there
      if data.is_a?(Hash) && data["refund"].is_a?(Hash) && (status < 300 || status == 409)
        return ConnectRefund.from_api(data)
      end
      raise @api.map_error(response) if status >= 400

      raise Internal::HttpTransport.unexpected("Unexpected refund response", response)
    end

    # Shows how the refund would be financed, without ordering it.
    def preview(ref, request)
      headers = { "On-Behalf-Of" => Internal::ConnectInput.ref(ref) }
      response = @api.send_raw("POST", Internal::BaseUrls::PANEL, PREVIEW_PATH, request.to_h, headers)
      raise @api.map_error(response) if response.status >= 400

      data = @api.decode_object(response)
      unless data["preview"].is_a?(Hash)
        raise Internal::HttpTransport.unexpected("Unexpected refund preview response", response)
      end

      ConnectRefundPreview.from_api(data)
    end
  end
end
