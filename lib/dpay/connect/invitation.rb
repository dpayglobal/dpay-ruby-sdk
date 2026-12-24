# frozen_string_literal: true

module DPay
  # Invitation of a representative or a beneficial owner of a company.
  class Invitation
    ROLE_REPRESENTATIVE = "representative"
    ROLE_BENEFICIAL_OWNER = "beneficial_owner"

    STATUS_PENDING = "pending"
    STATUS_CONTACT_VERIFIED = "contact_verified"
    STATUS_IDENTITY_IN_PROGRESS = "identity_in_progress"
    STATUS_IDENTITY_VERIFIED = "identity_verified"
    STATUS_COMPLETED = "completed"
    STATUS_EXPIRED = "expired"
    STATUS_CANCELLED = "cancelled"

    # hosted_url: personal link of the invited person; it contains a secret token - do not log it. status: one of the
    # STATUS_* constants; the list is open. expires_at: ISO 8601.
    attr_reader :invitation_id, :role, :external_ref, :hosted_url, :status, :expires_at, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @invitation_id = fields.integer_or_nil(data, "invitation_id") || 0
      @role = fields.string(data, "role") || ""
      @external_ref = fields.string(data, "external_ref")
      @hosted_url = fields.string(data, "hosted_url") || ""
      @status = fields.string(data, "status") || ""
      @expires_at = fields.string(data, "expires_at") || ""
      freeze
    end
  end
end
