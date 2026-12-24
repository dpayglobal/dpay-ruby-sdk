# frozen_string_literal: true

# Executes the "call" of a connect_vectors.json case on a DPay::ConnectClient.
module ConnectCall
  # Keys of a payment request read together with another one.
  READ = %w[value_minor currency transactionType url_success url_fail url_ipn user_agent user_ip].freeze
  PAYMENT_SETTERS = {
    "description" => ->(request, data) { request.with_description(data["description"]) },
    "custom" => ->(request, data) { request.with_custom(data["custom"]) },
    "reference" => ->(request, data) { request.with_reference(data["reference"]) },
    "email" => ->(request, data) { request.with_payer(DPay::Payer.create.with_email(data["email"])) },
    "creditcard" => ->(request, data) { request.with_credit_card(data["creditcard"]) },
    "blik_code" => lambda do |request, data|
      request.with_blik_code(data["blik_code"], data["user_agent"], data["user_ip"])
    end,
    "authorize_only" => ->(request, data) { request.with_authorize_only(data["authorize_only"]) },
    "recurring_alias" => ->(request, data) { request.with_recurring_alias(data["recurring_alias"]) },
    "card_recurring_alias" => ->(request, data) { request.with_card_recurring_alias(data["card_recurring_alias"]) },
    "card_recurring_operation" => lambda do |request, data|
      request.with_card_recurring_operation(data["card_recurring_operation"])
    end,
    "recurring_registration" => lambda do |request, data|
      recurring = data["recurring_registration"]
      request.with_recurring_registration(
        DPay::RecurringRegistration.create(recurring["label"], recurring["model"], recurring["terms_url"])
      )
    end,
    "register_card_recurring" => lambda do |request, data|
      request.with_card_recurring(DPay::CardRecurringRegistration.create(data["register_card_recurring"]["label"]))
    end,
    "webhook" => lambda do |request, data|
      request.with_webhook(DPay::WebhookTarget.create(data["webhook"]["url"], data["webhook"]["events"] || []))
    end,
    "payout" => lambda do |request, data|
      request.with_payout(DPay::PayoutInstruction.create(data["payout"]["positions"].map do |position|
        DPay::PayoutPosition.new(position["iban"], position["title"], DPay::Money.pln(position["amount_minor"]))
      end))
    end,
    "connect" => ->(request, data) { request.with_connect_fee(ConnectCall.fee(data["connect"])) }
  }.freeze

  module_function

  # Name of a method or a service of the file (camelCase) in Ruby.
  def name(camel_case)
    camel_case.gsub(/(?<=[a-z])[A-Z]/) { |letter| "_#{letter.downcase}" }
  end

  def run(client, call)
    service = call["service"]
    method = client.public_send(name(service)).public_method(name(call["method"]))
    values = call["args"].to_h { |key, value| [key.to_sym, argument(service, key, value)] }

    keywords = method.parameters.filter_map { |kind, key| key if %i[key keyreq].include?(kind) }
    positional = method.parameters.filter_map { |kind, key| key if %i[req opt].include?(kind) && values.key?(key) }
    unknown = values.keys - keywords - positional
    raise "Unknown args of #{service}.#{call["method"]}: #{unknown.join(", ")}" unless unknown.empty?

    result = method.call(*values.values_at(*positional), **values.slice(*keywords))
    result.is_a?(Enumerator) ? result.to_a : result
  end

  def argument(service, name, value)
    case name
    when "document" then document(value)
    when "request" then service == "payments" ? payment(value) : refund(value)
    else value
    end
  end

  def document(data)
    contents = data["content_base64"].unpack1("m0")
    if data.key?("document_id")
      return DPay::DocumentUpload.regulated(document_id: data["document_id"], filename: data["filename"],
                                            contents: contents)
    end

    DPay::DocumentUpload.create(document_type: data["document_type"], subject: data["subject"],
                                filename: data["filename"], contents: contents)
  end

  def money(data)
    DPay::Money.of(data["value_minor"], data["currency"] || "PLN")
  end

  def refund(data)
    request = DPay::ConnectRefundRequest.create(data["transaction_id"], data.key?("value_minor") ? money(data) : nil)
    request.with_reason(data["reason"]) if data.key?("reason")
    (data["item_refunds"] || []).each do |item|
      request.with_item_refund(item["item_ref"], DPay::Money.pln(item["amount_minor"]))
    end
    request
  end

  def payment(data)
    urls = DPay::ReturnUrls.new(data["url_success"], data["url_fail"], data["url_ipn"])
    request = DPay::RegisterPaymentRequest.create(money(data), data["transactionType"], urls)
    (data.keys - READ).each { |key| PAYMENT_SETTERS.fetch(key).call(request, data) }
    request
  end

  def fee(data)
    amount = data["fee_amount_minor"]
    fee = DPay::ConnectFee.create(amount.nil? ? nil : DPay::Money.pln(amount))
    (data["fee_allocation"] || []).each do |item|
      fee.with_allocation(item["item_ref"], DPay::Money.pln(item["paid_amount_minor"]),
                          DPay::Money.pln(item["fee_gross_minor"]))
    end
    fee
  end
end
