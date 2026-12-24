# frozen_string_literal: true

module DPay
  # Consents a new seller has to accept.
  class ConsentService
    def initialize(api)
      @api = api
    end

    # Current consents for new sellers. Show them, then pass the accepted IDs in "consents" of onboarding.create.
    # channel: your channel key; needed only when your channels have different consents.
    def list(channel: nil)
      ConsentList.from_api(@api.get("/consents", { "channel" => channel }))
    end
  end
end
