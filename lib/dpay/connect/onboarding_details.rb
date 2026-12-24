# frozen_string_literal: true

module DPay
  # Result of onboarding.get.
  class OnboardingDetails < Onboarding
    # next_action: DPay::NextAction or nil. invited: people invited to this onboarding (Array of DPay::Invitation),
    # oldest first.
    attr_reader :next_action, :invited

    def initialize(data)
      @next_action = Internal::ObjectFields.model_or_nil(data, "next_action", NextAction)
      @invited = Internal::ObjectFields.models(data, "invited", Invitation)
      super
    end
  end
end
