# frozen_string_literal: true

module DPay
  # Result of onboarding.update_representation.
  class OnboardingRepresentation < Onboarding
    # representation_mode: "solo", "co_representative" or "proxy".
    attr_reader :representation_mode

    def initialize(data)
      @representation_mode = Internal::ObjectFields.string(data, "representation_mode") || ""
      @requires_invitation_or_poa = Internal::ObjectFields.boolean(data, "requires_invitation_or_poa")
      super
    end

    # Whether other representatives must be invited or a power of attorney uploaded.
    def requires_invitation_or_poa?
      @requires_invitation_or_poa
    end
  end
end
