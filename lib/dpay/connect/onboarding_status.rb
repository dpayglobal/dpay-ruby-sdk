# frozen_string_literal: true

module DPay
  # Known values of the onboarding status. The list is open - treat an unknown value as "in progress".
  module OnboardingStatus
    # Draft created, contact not verified.
    STARTED = "started"
    IN_PROGRESS = "in_progress"
    # Agreement ready, nobody signed yet.
    AWAITING_SIGNATURE = "awaiting_signature"
    PARTIALLY_SIGNED = "partially_signed"
    # All signatures collected.
    AGREEMENT_SIGNED = "agreement_signed"
    # Waiting for the activation payment.
    PENDING_TRANSFER = "pending_transfer"
    # Account active.
    COMPLETED = "completed"
    UNDER_REVIEW = "under_review"
    # Blocked, or the relationship has ended (also after "completed").
    BLOCKED = "blocked"

    ALL = [
      STARTED, IN_PROGRESS, AWAITING_SIGNATURE, PARTIALLY_SIGNED, AGREEMENT_SIGNED, PENDING_TRANSFER, COMPLETED,
      UNDER_REVIEW, BLOCKED
    ].freeze
  end
end
