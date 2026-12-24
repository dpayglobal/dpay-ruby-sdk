# frozen_string_literal: true

module DPay
  # Result of onboarding.add_beneficiary.
  class AddedBeneficiary < Onboarding
    # beneficiary_uuid: store it - the API does not list beneficiaries, and remove_beneficiary needs it.
    attr_reader :beneficiary_uuid

    def initialize(data)
      @beneficiary_uuid = Internal::ObjectFields.string(data, "beneficiary_uuid") || ""
      super
    end
  end
end
