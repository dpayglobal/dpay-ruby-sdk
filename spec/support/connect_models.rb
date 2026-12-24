# frozen_string_literal: true

# Reads Connect models through their readers into Hashes named like the API response (connect_vectors.json).
module ConnectModels
  module_function

  # API field => reader; the fields given as names have a reader of the same name.
  def fields(*names, **readers)
    names.to_h { |name| [name.to_s, name] }.merge(readers.transform_keys(&:to_s)).freeze
  end

  ONBOARDING = fields(:id, :ref, :channel, :status)
  MERCHANT = fields(:ref, :channel, :status)

  READERS = {
    DPay::ConsentList => fields(:locale, :audience, data: :items),
    DPay::Consent => fields(:id, :key, :version, :title, :content_markdown, required: :required?),
    DPay::Onboarding => ONBOARDING,
    DPay::OnboardingDetails => ONBOARDING.merge(fields(:next_action, :invited)),
    DPay::OnboardingFinalization => ONBOARDING.merge(fields(:next_action, :missing)),
    DPay::OnboardingRepresentation => ONBOARDING.merge(
      fields(:representation_mode, requires_invitation_or_poa: :requires_invitation_or_poa?)
    ),
    DPay::UploadedDocument => ONBOARDING.merge(fields(:document_id)),
    DPay::AddedBeneficiary => ONBOARDING.merge(fields(:beneficiary_uuid)),
    DPay::NextAction => fields(:type, :status, :url, :expires_at, embeddable: :embeddable?),
    DPay::Invitation => fields(:invitation_id, :role, :external_ref, :hosted_url, :status, :expires_at),
    DPay::ActivationBank => fields(
      :bank_id, :bank_name, :logo, :country,
      supports_sender_account: :supports_sender_account?,
      supports_sole_trader_on_retail: :supports_sole_trader_on_retail?,
      supports_retail: :supports_retail?, supports_company: :supports_company?
    ),
    DPay::ActivationPayment => fields(:redirect_url, :status, :amount, :currency, :promo_code, simulated: :simulated?),
    DPay::ActivationStatus => fields(
      :status, :amount, :base_amount, :promo_code, :currency, :sender_account_match, :owner_result, :bank_id,
      :suggested_variant, paid: :paid?, promo_applied: :promo_applied?, owner_confirmed: :owner_confirmed?,
                          activated: :activated?
    ),
    DPay::OwnerVerification => fields(:redirect_url),
    DPay::Merchant => MERCHANT,
    DPay::MerchantDetails => MERCHANT.merge(fields(:balance, :balance_status, :connect_balance)),
    DPay::MerchantBalance => fields(:transfer, :paysafecard, :total, :currency),
    DPay::ConnectBalance => fields(:status, :currency, :live, :sandbox),
    DPay::ConnectBalanceAmounts => fields(
      :currency, :pending_minor, :available_minor, :delayed_minor, :reserved_minor, :refund_reserved_minor,
      :payout_reserved_minor, is_simulated: :simulated?
    ),
    DPay::MerchantTransaction => fields(
      :payment_id, :value, :status, :payment_method, :created_at, :paid_at, refunded_amount: :refunded_amount_minor
    ),
    DPay::Settlement => fields(
      :id, :state, :net, :fee, :gross, :currency, :created_at, :exported_at, :type, declined: :declined?
    ),
    DPay::SettlementDetails => fields(:settlement, :summary, :transactions, :meta),
    DPay::SettlementSummary => fields(:net, :fee, :gross, :count),
    DPay::SettlementTransaction => fields(
      :payment_id, :date, :net, :fee, :gross, :service_id, :service_name, :custom, :ipksef
    ),
    DPay::PageMeta => fields(:page, :per_page, :total, :total_pages),
    DPay::AccountFrame => fields(:embed_url, :expires_at),
    DPay::CursorPage => fields(:next_cursor, data: :items),
    DPay::RegisteredPayment => fields(transactionId: :transaction_id, msg: :message),
    DPay::ConnectRefund => fields(:id, :status, :missing),
    DPay::ConnectRefundMissing => fields(:seller_missing_minor, :operator_missing_minor),
    DPay::ConnectRefundPreview => fields(
      :reason, :funding_status, :missing, :plan, :refund_id, can_request: :can_request?, status: :refund_status
    ),
    DPay::ConnectRefundPlan => fields(
      :model, :currency, :refund_policy, :refund_minor, :fee_refund_net_minor, :fee_refund_vat_minor,
      :fee_refund_gross_minor, :fee_tax_code, :seller_fee_adjustment_minor, :seller_funding_minor,
      :operator_funding_minor, :cumulative_refunded_minor, :cumulative_fee_refunded_minor,
      :cumulative_fee_vat_refunded_minor, :item_refunds
    ),
    DPay::ConnectRefundPlanItem => fields(
      :item_ref, :amount_minor, :fee_refund_gross_minor, :fee_refund_vat_minor, :fee_refund_net_minor,
      :cumulative_refunded_minor, :cumulative_fee_refunded_minor
    ),
    DPay::ConnectPayoutResult => fields(:status, :payout, :available, :message),
    DPay::ConnectPayout => fields(:id, :status, :amount, :currency, :account)
  }.freeze

  # Models whose fields are wrapped in one key of the response.
  WRAPPED = {
    DPay::ActivationPayment => "data",
    DPay::ActivationStatus => "data",
    DPay::OwnerVerification => "data",
    DPay::ConnectRefund => "refund",
    DPay::ConnectRefundPreview => "preview"
  }.freeze

  # Objects of webhook events: "object" of the event => fields of the model returned by the reader of the same name.
  EVENT_OBJECTS = {
    "refund" => fields(:id, :payment, :status, :amount, :currency, :created, :succeeded_at, :failure),
    "merchant" => fields(:id, :status, :channel),
    "reverification" => fields(:id, :status),
    "authorization" => fields(:status, :revoked_at),
    "connect_seller_agreement" => fields(:id, :status, :channel, :accepted_at),
    "invitation" => fields(:id, :role, :status),
    "partner_payout" => fields(:id, :amount, :currency, :status, :paid_at)
  }.freeze

  def to_api(value)
    case value
    when DPay::Money then value.minor / 100.0
    when Array then value.map { |item| to_api(item) }
    when String, Integer, true, false, nil then value
    else
      data = READERS.fetch(value.class).transform_values { |reader| to_api(value.public_send(reader)) }
      WRAPPED.key?(value.class) ? { WRAPPED[value.class] => data } : data
    end
  end
end
