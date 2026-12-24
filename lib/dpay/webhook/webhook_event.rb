# frozen_string_literal: true

module DPay
  # Webhook event envelope: {id, type, api_version, created, livemode, service, [merchant_ref], data: {object}}.
  # data.object is available as a Hash (#object) and as a typed model of its kind: #payment, #refund,
  # #recurring_payment, #payout - amounts in minor units. Events sent only to a dpay Connect partner have #merchant,
  # #reverification, #authorization, #connect_seller_agreement, #invitation and #partner_payout.
  class WebhookEvent
    # created: event time in UTC ("YYYY-MM-DDTHH:MM:SSZ") - not the delivery time, do not use it against replays.
    # service: nil for account events (payouts), partner events and test events. merchant_ref: reference of the seller
    # (the On-Behalf-Of value), only in events sent to a dpay Connect partner; nil for the partner's own payouts and
    # test events. object_type: "payment", "refund", "recurring_payment", "payout", "webhook_endpoint", and for a dpay
    # Connect partner also "merchant", "reverification", "authorization", "connect_seller_agreement", "invitation",
    # "partner_payout".
    attr_reader :id, :type, :api_version, :created, :service, :merchant_ref, :object, :object_type, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      @raw = data
      @id = string(data["id"]) || ""
      @type = string(data["type"]) || ""
      @api_version = string(data["api_version"])
      @created = string(data["created"])
      @livemode = data["livemode"] != false
      @service = string(data["service"])
      @merchant_ref = string(data["merchant_ref"])
      envelope = data["data"]
      object = envelope.is_a?(Hash) ? envelope["object"] : nil
      @object = object.is_a?(Hash) ? object : {}
      @object_type = string(@object["object"])
      freeze
    end

    def livemode?
      @livemode
    end

    # The "payment" object of payment.* events (DPay::PaymentObject); nil for other objects.
    def payment
      @object_type == "payment" ? PaymentObject.from_api(@object) : nil
    end

    # The "refund" object of refund.* events (DPay::RefundObject); nil for other objects.
    def refund
      @object_type == "refund" ? RefundObject.from_api(@object) : nil
    end

    # The "recurring_payment" object of recurring_payment.* events (DPay::RecurringPaymentObject); nil for other
    # objects.
    def recurring_payment
      @object_type == "recurring_payment" ? RecurringPaymentObject.from_api(@object) : nil
    end

    # The "payout" object of payout.* events (DPay::PayoutObject); nil for other objects.
    def payout
      @object_type == "payout" ? PayoutObject.from_api(@object) : nil
    end

    # The "merchant" object of merchant.updated events (DPay::MerchantObject); nil for other objects.
    def merchant
      @object_type == "merchant" ? MerchantObject.from_api(@object) : nil
    end

    # The "reverification" object of reverification.submitted events (DPay::ReverificationObject); nil for other
    # objects.
    def reverification
      @object_type == "reverification" ? ReverificationObject.from_api(@object) : nil
    end

    # The "authorization" object of authorization.revoked events (DPay::AuthorizationObject); nil for other objects.
    def authorization
      @object_type == "authorization" ? AuthorizationObject.from_api(@object) : nil
    end

    # The "connect_seller_agreement" object of connect.seller_agreement.accepted events
    # (DPay::ConnectSellerAgreementObject); nil for other objects.
    def connect_seller_agreement
      @object_type == "connect_seller_agreement" ? ConnectSellerAgreementObject.from_api(@object) : nil
    end

    # The "invitation" object of invitation.* events (DPay::InvitationObject); nil for other objects.
    def invitation
      @object_type == "invitation" ? InvitationObject.from_api(@object) : nil
    end

    # The "partner_payout" object of partner_payout.* events (DPay::PartnerPayoutObject); nil for other objects.
    def partner_payout
      @object_type == "partner_payout" ? PartnerPayoutObject.from_api(@object) : nil
    end

    private

    def string(value)
      value.is_a?(String) ? value : nil
    end
  end
end
