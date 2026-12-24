# frozen_string_literal: true

module DPay
  # Invitations of the other representatives and beneficial owners of a company.
  class InvitationService
    def initialize(api)
      @api = api
    end

    # Invites a person by e-mail and SMS. With your own external_ref a repeated call returns the existing invitation
    # (also a cancelled or expired one) and sends nothing; without it every call invites again.
    #
    # data: role (Invitation::ROLE_*), first_name, last_name, email, phone (9 digits without a country prefix),
    # external_ref, power_of_attorney_document_id (UploadedDocument#document_id of the power of attorney).
    def create(ref, data)
      Invitation.from_api(@api.post(path(ref), Internal::ConnectInput.data(data)))
    end

    # All invitations of the onboarding, oldest first.
    def list(ref)
      Internal::ObjectFields.models(@api.get(path(ref)), "invitations", Invitation)
    end

    # Sends the invitation again and extends it. At most once a minute: earlier the API answers with a RateLimitError
    # without retry_after.
    def resend(ref, id)
      Invitation.from_api(@api.post("#{path(ref)}/#{Internal::ConnectInput.id(id)}/resend"))
    end

    def cancel(ref, id)
      Invitation.from_api(@api.delete("#{path(ref)}/#{Internal::ConnectInput.id(id)}"))
    end

    private

    def path(ref)
      "/onboarding/#{Internal::ConnectInput.ref(ref)}/invitations"
    end
  end
end
