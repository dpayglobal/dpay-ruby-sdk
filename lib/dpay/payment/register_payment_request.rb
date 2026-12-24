# frozen_string_literal: true

require "resolv"

module DPay
  class RegisterPaymentRequest
    BLIK_CODE = /\A\d{6}\z/
    PARTNER_PLATFORM = /\A[A-Z0-9]{1,64}\z/
    HTTP_URL = %r{\Ahttps?://[^\s]+\z}
    CONTROL_CHARACTERS = /[\x00-\x1F\x7F]/
    RECURRING_ALIAS_MAX = 128
    REFERENCE_MAX = 64
    TOGGLES = { "creditcard" => :@credit_card, "paysafecard" => :@paysafecard, "blik" => :@blik,
                "installment" => :@installment, "paypal" => :@paypal, "nobanks" => :@no_banks }.freeze
    RECURRING_CONFLICTS = %w[blik_alias register_blik_alias register_card_recurring card_recurring_alias].freeze
    # Channels the API refuses as a direct "channel".
    FORBIDDEN_CHANNELS = %w[tester paypal installment paysafecard].freeze
    PHONE_NUMBER_LENGTH = (9..15)
    ALIAS_IPN_URL_MAX = 500
    EFAKTURA_CONFLICTS = %w[blik_code blik_alias register_blik_alias recurring_registration recurring_alias
                            register_card_recurring card_recurring_alias].freeze
    # Fields dpay Connect does not support (ConnectClient).
    CONNECT_UNSUPPORTED = %w[payout authorize_only recurring_registration recurring_alias register_card_recurring
                             card_recurring_alias card_recurring_operation].freeze

    attr_reader :amount

    def self.create(amount, transaction_type, urls)
      new(amount, transaction_type, urls)
    end

    def initialize(amount, transaction_type, urls)
      TransactionType.assert_valid(transaction_type)

      @amount = amount
      @transaction_type = transaction_type
      @urls = urls
      @optional = {}
      @recurring_registration = nil
      @connect_fee = nil
    end

    def with_description(description)
      set("description", description)
    end

    def with_custom(custom)
      set("custom", custom)
    end

    def with_payer(payer)
      @payer = payer
      self
    end

    def with_accept_tos(accept_tos)
      set("accept_tos", accept_tos)
    end

    # Direct payment channel (bank or method ID, e.g. "373" for MB WAY), skipping the dpay gateway. A channel requires
    # the payer's email and name (with_payer) and with_accept_tos; it cannot be tester, paypal, installment or
    # paysafecard. An empty string is sent as before 0.3.0 and means no channel (the API turns it into null).
    def with_channel(channel)
      if FORBIDDEN_CHANNELS.include?(channel)
        raise InvalidArgumentError, %(Channel "#{channel}" cannot be used as a direct payment channel)
      end

      set("channel", channel)
    end

    def with_credit_card(enabled)
      @credit_card = enabled
      self
    end

    def with_paysafecard(enabled)
      @paysafecard = enabled
      self
    end

    def with_blik(enabled)
      @blik = enabled
      self
    end

    def with_installment(enabled)
      @installment = enabled
      self
    end

    def with_paypal(enabled)
      @paypal = enabled
      self
    end

    def with_no_banks(disabled)
      @no_banks = disabled
      self
    end

    # Payer's phone (MB WAY "+351...", 9-15 characters). The currency must be the currency of the amount; since 0.3.0
    # currency_code is taken from the amount anyway (DPay::Money.of(500, DPay::Currency::EUR)).
    def with_phone_number(phone_number, currency_code)
      unless phone_number.is_a?(String) && PHONE_NUMBER_LENGTH.cover?(phone_number.length)
        raise InvalidArgumentError, "Phone number must be 9-15 characters"
      end

      assert_amount_currency(currency_code)
      set("phone_number", phone_number)
      set("currency_code", currency_code)
    end

    # Sends currency_code explicitly. Optional since 0.3.0: a non-PLN amount sends its currency on its own. The code
    # must be the currency of the amount.
    def with_currency_code(currency_code)
      assert_amount_currency(currency_code)
      set("currency_code", currency_code)
    end

    def with_partner_platform(partner_platform)
      unless partner_platform.is_a?(String) && PARTNER_PLATFORM.match?(partner_platform)
        raise InvalidArgumentError, "Partner platform must match ^[A-Z0-9]{1,64}$"
      end

      set("partner_platform", partner_platform)
    end

    def with_blik_code(blik_code, user_agent, user_ip)
      raise InvalidArgumentError, "BLIK code must be exactly 6 digits" unless BLIK_CODE.match?(blik_code.to_s)
      raise InvalidArgumentError, "blik_code cannot be combined with blik_alias" if @optional.key?("blik_alias")

      set("blik_code", blik_code)
      set("user_agent", user_agent)
      set("user_ip", user_ip)
    end

    def with_blik_alias(alias_value, user_agent, user_ip)
      if %w[blik_code register_blik_alias recurring_alias].any? { |key| @optional.key?(key) } ||
         !@recurring_registration.nil?
        raise InvalidArgumentError,
              "blik_alias cannot be combined with blik_code, alias registration or recurring payments"
      end

      set("blik_alias", alias_value)
      set("user_agent", user_agent)
      set("user_ip", user_ip)
    end

    def with_register_blik_alias(registration)
      if @optional.key?("blik_alias")
        raise InvalidArgumentError, "register_blik_alias cannot be combined with blik_alias"
      end

      set("register_blik_alias", registration.to_h)
    end

    # Registers a recurring payment together with this payment. Requires the customer's BLIK code (with_blik_code)
    # and transactionType "transfers"; the amount may be 0 (consent only) or an initial fee.
    def with_recurring_registration(registration)
      @recurring_registration = registration
      self
    end

    # Charges a registered recurring payment server-to-server (no BLIK code): transactionType "transfers", amount
    # above 0. The alias is appended to the checksum, binding the charge to that customer.
    def with_recurring_alias(alias_value)
      unless alias_value.is_a?(String) && !alias_value.empty? && alias_value.bytesize <= RECURRING_ALIAS_MAX
        raise InvalidArgumentError, "Recurring alias must be 1-128 characters"
      end

      set("recurring_alias", alias_value)
    end

    # Payer's user agent and IP for a recurring charge (optional there; BLIK code and alias payments set them in
    # with_blik_code / with_blik_alias).
    def with_client_context(user_agent, user_ip)
      raise InvalidArgumentError, %(Invalid user IP "#{user_ip}") unless ip_address?(user_ip)

      set("user_agent", user_agent)
      set("user_ip", user_ip)
    end

    # Sends this payment's events (and later events of its refunds and recurring payment) also to this URL, signed
    # with the service's webhook secret. Not part of the checksum.
    def with_webhook(webhook)
      webhook.assert_events_allowed(WebhookEventType::PAYMENT_REGISTRATION, "a payment registration")
      set("webhook", webhook.to_h)
    end

    # Your reference of the payment (max 64 characters), returned as references.merchant in webhooks.
    def with_reference(reference)
      trimmed = reference.is_a?(String) ? Internal::PHP.trim(reference) : ""
      if trimmed.empty? || trimmed.length > REFERENCE_MAX || CONTROL_CHARACTERS.match?(trimmed)
        raise InvalidArgumentError, "Reference must be 1-64 characters without control characters"
      end

      set("reference", trimmed)
    end

    # Address of alias_update notifications (BLIK OneClick and recurring payments), max 500 characters.
    def with_alias_ipn_url(url)
      unless url.is_a?(String) && url.length <= ALIAS_IPN_URL_MAX && HTTP_URL.match?(url)
        raise InvalidArgumentError, %(Invalid alias IPN URL "#{url}")
      end

      set("alias_ipn_url", url)
    end

    def with_no_delay(no_delay)
      set("no_delay", no_delay)
    end

    def with_card_recurring(registration)
      if @optional.key?("card_recurring_alias")
        raise InvalidArgumentError, "register_card_recurring cannot be combined with card_recurring_alias"
      end

      set("register_card_recurring", registration.to_h)
    end

    def with_card_recurring_alias(alias_value)
      if @optional.key?("register_card_recurring")
        raise InvalidArgumentError, "card_recurring_alias cannot be combined with register_card_recurring"
      end

      set("card_recurring_alias", alias_value)
    end

    def with_authorize_only(authorize_only)
      set("authorize_only", authorize_only)
    end

    def with_card_recurring_operation(operation)
      CardRecurringOperation.assert_valid(operation)
      set("card_recurring_operation", operation)
    end

    def with_payout(payout)
      set("payout", payout.to_h)
    end

    def with_billing_address(billing_address)
      set("billing_address", billing_address)
    end

    def with_shipping_address(shipping_address)
      set("shipping_address", shipping_address)
    end

    def with_device_info(device_info)
      set("device_info", device_info.to_h)
    end

    def with_products(products)
      set("products", products)
    end

    def with_efaktura(invoice = nil)
      unless @transaction_type == TransactionType::TRANSFERS
        raise InvalidArgumentError, %(efaktura is allowed only for transactionType "transfers")
      end

      set("efaktura", true)
      invoice.nil? ? self : set("invoice", invoice.to_h)
    end

    # Partner fee of this payment (DPay::ConnectFee). Only for payments registered with DPay::ConnectClient -
    # DPay::Client rejects a request that carries it.
    def with_connect_fee(fee)
      @connect_fee = fee
      self
    end

    # Body of a merchant registration (DPay::Client), without the checksum.
    def to_body(service)
      raise InvalidArgumentError, "A Connect fee can be used only with DPay::ConnectClient" unless @connect_fee.nil?

      { "service" => service }.merge(body_fields)
    end

    # Body of an on-behalf registration (DPay::ConnectClient): no service and no checksum. Rejects what dpay Connect
    # does not support; the choice of payment methods is checked by the API.
    def to_connect_body
      assert_connect_scope
      body = body_fields
      return body if @connect_fee.nil?

      fee = @connect_fee.to_h
      raise InvalidArgumentError, "Connect fee needs an amount or an allocation" if fee.empty?

      body.merge("connect" => fee)
    end

    private

    def body_fields
      assert_recurring_combination
      assert_direct_channel
      assert_efaktura_combination

      # @type var body: Hash[String, untyped]
      body = {
        "value" => @amount.to_decimal,
        "transactionType" => @transaction_type,
        "url_success" => @urls.success,
        "url_fail" => @urls.fail
      }
      body["url_ipn"] = @urls.ipn unless @urls.ipn.nil?

      append(body, "description")
      append(body, "custom")
      append_payer(body)
      append(body, "accept_tos")
      append(body, "channel")
      append_toggles(body)
      append(body, "phone_number")
      currency_code = @optional.fetch("currency_code") { @amount.currency == Currency::PLN ? nil : @amount.currency }
      # The API registers an amount without currency_code in PLN
      body["currency_code"] = currency_code unless currency_code.nil?
      %w[partner_platform user_agent user_ip blik_code blik_alias register_blik_alias].each { |key| append(body, key) }
      body["recurring_registration"] = @recurring_registration.to_h unless @recurring_registration.nil?
      %w[recurring_alias alias_ipn_url no_delay register_card_recurring card_recurring_alias authorize_only
         card_recurring_operation payout billing_address shipping_address device_info products efaktura invoice
         webhook reference].each { |key| append(body, key) }

      body
    end

    def set(key, value)
      @optional[key] = value
      self
    end

    def append(body, key)
      body[key] = @optional[key] if @optional.key?(key)
    end

    def append_payer(body)
      return if @payer.nil?

      body["email"] = @payer.email unless @payer.email.nil?
      body["client_name"] = @payer.first_name unless @payer.first_name.nil?
      body["client_surname"] = @payer.last_name unless @payer.last_name.nil?
    end

    def append_toggles(body)
      TOGGLES.each do |key, variable|
        flag = instance_variable_defined?(variable) ? instance_variable_get(variable) : nil
        body[key] = flag ? 1 : 0 unless flag.nil?
      end
    end

    def assert_connect_scope
      Internal::ConnectInput.pln(@amount, "Payment amount")
      unless @transaction_type == TransactionType::TRANSFERS
        raise InvalidArgumentError, %(dpay Connect supports only transactionType "transfers")
      end

      field = CONNECT_UNSUPPORTED.find do |key|
        key == "recurring_registration" ? !@recurring_registration.nil? : @optional[key]
      end
      raise InvalidArgumentError, "#{field} is not supported by dpay Connect" unless field.nil?
    end

    def assert_amount_currency(currency_code)
      Currency.assert_valid(currency_code)
      return if currency_code == @amount.currency

      raise InvalidArgumentError,
            %(Currency code "#{currency_code}" does not match the amount currency "#{@amount.currency}" - ) +
            %(create the amount with DPay::Money.of(..., "#{currency_code}"))
    end

    def channel?
      channel = @optional["channel"]
      !channel.nil? && channel != ""
    end

    # MB WAY (mb_way_direct) needs channel 373 and the full device info; any direct channel needs the payer's email,
    # name and the terms acceptance - otherwise the API answers 422.
    def assert_direct_channel
      if @transaction_type == TransactionType::MB_WAY_DIRECT
        unless channel?
          raise InvalidArgumentError, %(transactionType "mb_way_direct" requires a channel (with_channel("373")))
        end

        device_info = @optional["device_info"]
        unless device_info.is_a?(Hash) && device_info.key?("browserJavaEnabled")
          raise InvalidArgumentError, 'transactionType "mb_way_direct" requires device info with ' \
                                      "browserJavaEnabled (with_device_info)"
        end
      end
      return unless channel?

      payer = @payer
      if payer.nil? || payer.email.nil? || payer.first_name.to_s.empty? || payer.last_name.to_s.empty?
        raise InvalidArgumentError, "A direct channel requires the payer's email, first name and last name (with_payer)"
      end
      return unless @optional["accept_tos"].nil?

      raise InvalidArgumentError, "A direct channel requires the terms acceptance (with_accept_tos)"
    end

    def assert_efaktura_combination
      return if @optional["efaktura"].nil?

      conflict = EFAKTURA_CONFLICTS.find do |key|
        key == "recurring_registration" ? !@recurring_registration.nil? : !@optional[key].nil?
      end
      raise InvalidArgumentError, "efaktura cannot be combined with #{conflict}" unless conflict.nil?
    end

    def ip_address?(value)
      value.is_a?(String) && !value.include?("%") &&
        (Resolv::IPv4::Regex.match?(value) || Resolv::IPv6::Regex.match?(value))
    end

    # Checked when the body is built, like the API: a registration needs the BLIK code and excludes "channel",
    # a charge needs an amount above 0 and excludes "blik_code"; both exclude the other alias kinds.
    def assert_recurring_combination
      charge = !@optional["recurring_alias"].nil?
      return if @recurring_registration.nil? && !charge

      if !@recurring_registration.nil? && charge
        raise InvalidArgumentError, "recurring_registration cannot be combined with recurring_alias"
      end
      unless @transaction_type == TransactionType::TRANSFERS
        raise InvalidArgumentError, %(Recurring payments require transactionType "transfers")
      end

      assert_recurring_requirements(charge)
      conflict = (RECURRING_CONFLICTS + [charge ? "blik_code" : "channel"]).find do |key|
        key == "channel" ? channel? : !@optional[key].nil?
      end
      raise InvalidArgumentError, "#{conflict} cannot be combined with a recurring payment" unless conflict.nil?
    end

    def assert_recurring_requirements(charge)
      if charge
        raise InvalidArgumentError, "A recurring charge requires an amount above 0" unless @amount.minor.positive?
      elsif @optional["blik_code"].nil?
        raise InvalidArgumentError, "recurring_registration requires the customer's BLIK code (with_blik_code)"
      end
    end
  end
end
