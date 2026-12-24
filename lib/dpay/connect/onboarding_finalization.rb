# frozen_string_literal: true

module DPay
  # Result of onboarding.finalize: what is missing and the next step.
  class OnboardingFinalization < Onboarding
    # next_action: DPay::NextAction or nil. missing: codes of missing data, e.g. "bank.account_missing",
    # "documents.required"; empty when complete. The list of codes is open.
    attr_reader :next_action, :missing

    def initialize(data)
      @next_action = Internal::ObjectFields.model_or_nil(data, "next_action", NextAction)
      @missing = Internal::ObjectFields.strings(data, "missing").freeze
      @complete = data["missing"] == []
      super
    end

    def complete?
      @complete
    end
  end
end
