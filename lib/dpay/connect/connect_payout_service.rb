# frozen_string_literal: true

module DPay
  # Payouts of the balance of a seller.
  class ConnectPayoutService
    def initialize(api)
      @api = api
    end

    # Orders a payout of the whole available balance to the seller's account on file.
    #
    # A failed payout is returned, not raised - check ConnectPayoutResult#failed?. After a network error
    # (TransportError) or a 5xx repeat the call with the same key: when the seller's channel has Connect terms, the same
    # payout is returned with its current status. Other sellers have no such protection - the API ignores the key there,
    # and a repeat after the first payout has finished orders another one. A new attempt after a failed payout needs a
    # new key. The SDK never repeats a request on its own.
    #
    # idempotency_key: 1-100 characters: letters, digits, "_", ".", ":", "-"; unique across all your sellers.
    def create(ref, idempotency_key:)
      response = @api.partner_raw(
        "POST",
        "/merchants/#{Internal::ConnectInput.ref(ref)}/payouts",
        {},
        { "Idempotency-Key" => Internal::ConnectInput.operation_key(idempotency_key) }
      )
      status = response.status
      decoded = response.decode_json
      data = decoded.is_a?(Hash) ? decoded : {}

      # A failed payout (409) has an object under "payout"; an error has false there, or no such key
      raise @api.map_error(response) if status >= 400 && !(status == 409 && data["payout"].is_a?(Hash))
      unless data["status"].is_a?(String)
        raise Internal::HttpTransport.unexpected("Unexpected payout response", response)
      end

      ConnectPayoutResult.from_api(data)
    end
  end
end
