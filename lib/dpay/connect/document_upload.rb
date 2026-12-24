# frozen_string_literal: true

module DPay
  # Document for onboarding.upload_document: PDF, PNG, JPG or TIFF, up to 5 MB.
  class DocumentUpload
    TYPE_POWER_OF_ATTORNEY = "power_of_attorney"
    TYPE_ID_CARD = "id_card"
    TYPE_PASSPORT = "passport"
    TYPE_BENEFICIAL_OWNER_DOC = "beneficial_owner_doc"
    TYPE_KRS = "krs"
    TYPE_CEIDG = "ceidg"
    TYPE_OTHER = "other"

    # document_type: one of the TYPE_* constants. subject: whom or what the document concerns, up to 64 characters.
    # filename: with the extension - it decides the file type. contents: raw bytes of the file, not base64
    # (File.binread).
    def self.create(document_type:, subject:, filename:, contents:)
      new({ "document_type" => document_type, "subject" => subject }, filename, contents)
    end

    # A document required for a regulated activity. document_id: ID of the required document, received from dpay (not
    # UploadedDocument#document_id).
    def self.regulated(document_id:, filename:, contents:)
      new({ "document_id" => document_id }, filename, contents)
    end

    private_class_method :new

    def initialize(classification, filename, contents)
      raise InvalidArgumentError, "Document contents must be a String" unless contents.is_a?(String)

      @classification = classification
      @filename = filename
      @contents = contents
      freeze
    end

    def to_h
      @classification.merge("filename" => @filename, "content_base64" => [@contents].pack("m0"))
    end
  end
end
