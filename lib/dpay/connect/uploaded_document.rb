# frozen_string_literal: true

module DPay
  # Result of onboarding.upload_document.
  class UploadedDocument < Onboarding
    # document_id: ID of the stored file, e.g. for power_of_attorney_document_id of an invitation. It is not the ID of a
    # regulated document (DocumentUpload.regulated).
    attr_reader :document_id

    def initialize(data)
      @document_id = Internal::ObjectFields.integer_or_nil(data, "document_id") || 0
      super
    end
  end
end
