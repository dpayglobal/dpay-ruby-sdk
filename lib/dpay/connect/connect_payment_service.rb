# frozen_string_literal: true

module DPay
  # Payments registered on behalf of a seller.
  class ConnectPaymentService
    PATH = "/api/v1_0/payments/register"
    REPLAY_HEADER = "Idempotent-Replay"

    def initialize(api)
      @api = api
    end

    # Registers a payment for the seller (ref: your reference of the seller). The request is the same
    # RegisterPaymentRequest as in DPay::Client, limited to PLN, transactionType "transfers", BLIK and online transfers;
    # with_connect_fee sets your fee for this payment.
    #
    # idempotency_key (1-190 printable ASCII characters, per seller) decides whether the buyer is charged twice:
    # - after a network error (TransportError) or a 5xx (ApiServerError) repeat the call with the same key and the same
    #   data - an already registered payment is returned with idempotent_replay?;
    # - ApiError (HTTP 409) with the error_code "PAYMENT_IN_PROGRESS" or "PAYMENT_PENDING_RECONCILIATION" means that the
    #   outcome is not known yet - check the payment before you use another key;
    # - a declined payment (PaymentRejectedError) is replayed for the same key, so a new attempt needs a new key.
    # The SDK never repeats a request on its own.
    def register(ref, request, idempotency_key:)
      headers = {
        "On-Behalf-Of" => Internal::ConnectInput.ref(ref),
        "Idempotency-Key" => Internal::ConnectInput.registration_key(idempotency_key)
      }
      response = @api.send_raw("POST", Internal::BaseUrls::API_PAYMENTS, PATH, request.to_connect_body, headers)
      raise @api.map_error(response) if response.status >= 400

      data = @api.decode_object(response)
      replay = response.header(REPLAY_HEADER).to_s.casecmp?("true")
      raise PaymentRejectedError.from_api(data, replay) if data["error"] == true || data["status"] == false

      RegisteredPayment.from_api(data, Currency::PLN, replay)
    end
  end
end
