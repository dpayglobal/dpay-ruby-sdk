# frozen_string_literal: true

module DPay
  # Client of dpay Connect: a platform (partner) onboards sellers and operates on their behalf with its own API key. It
  # is separate from DPay::Client, because a partner has no service name and no Secret Hash.
  #
  # Every seller is addressed by the partner's own reference (ref: letters, digits, ".", "_", "-"). Keep references
  # unique across all your channels. The mode (sandbox or live) follows the partner account, not the key prefix.
  class ConnectClient
    attr_reader :config, :consents, :onboarding, :invitations, :activation, :merchants, :payments, :refunds, :payouts

    def initialize(api_key:, timeout: Config::DEFAULT_TIMEOUT, http_client: nil, base_urls: nil)
      @config = ConnectConfig.new(api_key: api_key, timeout: timeout, http_client: http_client, base_urls: base_urls)

      transport = @config.http_client || HTTP::NetHTTPClient.new(@config.timeout)
      api = Internal::ConnectRequestor.new(
        Internal::HttpTransport.new(@config.base_urls, transport, @config.api_key)
      )

      @consents = ConsentService.new(api)
      @onboarding = OnboardingService.new(api)
      @invitations = InvitationService.new(api)
      @activation = ActivationService.new(api)
      @merchants = MerchantService.new(api)
      @payments = ConnectPaymentService.new(api)
      @refunds = ConnectRefundService.new(api)
      @payouts = ConnectPayoutService.new(api)
      freeze
    end
  end
end
