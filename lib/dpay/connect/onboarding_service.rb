# frozen_string_literal: true

module DPay
  # Onboarding of a seller: create a draft, fill in the data segments, then finalize and send the seller to
  # next_action.url.
  #
  # Segment data are Hashes named by the API fields (String or Symbol keys) and sent exactly as given: a missing key is
  # not sent, nil is sent as null. The API validates them and answers with InvalidRequestError (field_errors). Every
  # update replaces the whole segment, so send all its fields each time. The fields are listed in the RBS signatures.
  class OnboardingService
    PATH = "/onboarding"

    def initialize(api)
      @api = api
    end

    # Creates a draft. Repeating the same call after a network error ends with a validation error on "email", because
    # the address is already taken - check with get first and create again only after NotFoundError.
    #
    # data: partner_external_ref (required; your own reference of the seller: at most 128 letters, digits, ".", "_",
    # "-"), first_name, last_name, email, phone (9 digits without a country prefix), consents (Array of Consent#id),
    # channel (needed only when you have several).
    def create(data)
      Onboarding.from_api(@api.post(PATH, Internal::ConnectInput.new_onboarding(data)))
    end

    def get(ref)
      OnboardingDetails.from_api(@api.get(path(ref)))
    end

    # One page of onboardings (CursorPage of Onboarding), newest first. per_page: up to 200 (API default 50). cursor:
    # next_cursor of the previous page.
    def list(per_page: nil, cursor: nil)
      CursorPage.from_api(@api.get(PATH, { "per_page" => per_page, "cursor" => cursor }), Onboarding)
    end

    # Iterates over all onboardings page by page, newest first. Without a block returns an Enumerator.
    def iterate(per_page: nil, cursor: nil, &block)
      return enum_for(:iterate, per_page: per_page, cursor: cursor) if block.nil?

      CursorPage.each_item(cursor, block) { |next_cursor| list(per_page: per_page, cursor: next_cursor) }
    end

    # Checks what is missing and returns the next step. It changes nothing and can be repeated in every state.
    def finalize(ref)
      OnboardingFinalization.from_api(@api.post("#{path(ref)}/finalize"))
    end

    # Company data. With has_nip: false the seller becomes a natural person and company data are cleared.
    def update_company(ref, data)
      update(ref, "company", data)
    end

    # Payout account and business profile; turnover and avg_transaction_value in whole PLN. Set the company segment
    # first.
    def update_bank_account(ref, data)
      update(ref, "bank-account", data)
    end

    # Identity of a natural person or a sole trader (not of a company representative). document_type: 1 national ID
    # card, 2 residence card, 3 passport.
    def update_identity(ref, data)
      update(ref, "identity", data)
    end

    # Whether the person who fills in the onboarding may represent the company. Companies only.
    def update_representation(ref, is_representative)
      OnboardingRepresentation.from_api(
        @api.patch("#{path(ref)}/representation", { "is_representative" => is_representative })
      )
    end

    # Stores a document (DocumentUpload). Every call stores another file - do not repeat it blindly.
    def upload_document(ref, document)
      UploadedDocument.from_api(@api.post("#{path(ref)}/documents", document.to_h))
    end

    # Adds a beneficial owner of a company. The same PESEL replaces the entry, so the call can be repeated.
    # document_type: 1 national ID card, 4 passport (other values than in update_identity); the date is
    # document_expiration.
    def add_beneficiary(ref, data)
      AddedBeneficiary.from_api(@api.post("#{path(ref)}/beneficiaries", Internal::ConnectInput.data(data)))
    end

    # uuid: AddedBeneficiary#beneficiary_uuid.
    def remove_beneficiary(ref, uuid)
      Onboarding.from_api(@api.delete("#{path(ref)}/beneficiaries/#{Internal::ConnectInput.segment(uuid, "uuid")}"))
    end

    private

    def update(ref, segment, data)
      Onboarding.from_api(@api.patch("#{path(ref)}/#{segment}", Internal::ConnectInput.data(data)))
    end

    def path(ref)
      "#{PATH}/#{Internal::ConnectInput.ref(ref)}"
    end
  end
end
