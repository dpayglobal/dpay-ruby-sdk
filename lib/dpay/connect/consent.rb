# frozen_string_literal: true

module DPay
  # One consent text shown to a new seller.
  class Consent
    # id: pass it in "consents" of onboarding.create; it changes with every new version of the text. key: stable name,
    # e.g. "terms", "privacy".
    attr_reader :id, :key, :version, :title, :content_markdown, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @id = fields.integer_or_nil(data, "id") || 0
      @key = fields.string(data, "key") || ""
      @version = fields.string(data, "version") || ""
      @required = fields.boolean(data, "required")
      @title = fields.string(data, "title") || ""
      @content_markdown = fields.string(data, "content_markdown") || ""
      freeze
    end

    def required?
      @required
    end
  end
end
