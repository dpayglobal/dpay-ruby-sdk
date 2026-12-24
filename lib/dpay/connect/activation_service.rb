# frozen_string_literal: true

module DPay
  # Activation payment of a new seller and the check of the account owner. When the API answers 503 (ApiServerError),
  # send the seller to next_action.url of the onboarding instead.
  class ActivationService
    PURPOSE_ACTIVATION_PAYMENT = "activation_payment"
    PURPOSE_ACCOUNT_OWNERSHIP = "account_ownership"

    VARIANT_RETAIL = "retail"
    VARIANT_COMPANY = "company"

    def initialize(api)
      @api = api
    end

    # Banks for the activation payment, or for verify_owner with PURPOSE_ACCOUNT_OWNERSHIP.
    def banks(ref, purpose: nil)
      Internal::ObjectFields.models(@api.get("#{path(ref)}/banks", { "purpose" => purpose }), "data", ActivationBank)
    end

    # Starts the activation payment. A repeated call resumes the open attempt (and then ignores another bank or promo
    # code), so it does not charge twice.
    #
    # data: bank_id, account_variant (VARIANT_*), promo_code.
    def start(ref, data)
      ActivationPayment.from_api(@api.post(path(ref), Internal::ConnectInput.data(data)))
    end

    # promo: promo code to preview the price with; an unknown code is ignored.
    def status(ref, promo: nil)
      ActivationStatus.from_api(@api.get(path(ref), { "promo" => promo }))
    end

    # Starts a check of the account owner at the bank. Every call opens a new session.
    #
    # data: bank_id, account_variant; without them the bank and the variant of the activation payment are used.
    def verify_owner(ref, data = {})
      OwnerVerification.from_api(@api.post("#{path(ref)}/verify-owner", Internal::ConnectInput.data(data)))
    end

    private

    def path(ref)
      "/onboarding/#{Internal::ConnectInput.ref(ref)}/activation"
    end
  end
end
