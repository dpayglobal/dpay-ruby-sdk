# frozen_string_literal: true

module DPay
  # The "invitation" object of invitation.* events (dpay Connect partner). Decide by the event type: invitation.signed
  # usually carries the status "completed".
  class InvitationObject
    # id: your external_ref of the invitation (not its numeric ID); nil when it was created without one. role:
    # "representative" or "beneficial_owner".
    attr_reader :id, :role, :status, :raw

    def self.from_api(data)
      new(data)
    end

    def initialize(data)
      fields = Internal::ObjectFields
      @raw = data
      @id = fields.string(data, "id")
      @role = fields.string(data, "role")
      @status = fields.string(data, "status")
      freeze
    end
  end
end
