# frozen_string_literal: true

require "dpay/testing"
require "uri"

RSpec.describe "Shared Connect vectors" do
  let(:errors) do
    {
      "value_error" => DPay::InvalidArgumentError,
      "api_error" => DPay::ApiError,
      "authentication_error" => DPay::AuthenticationError,
      "access_denied_error" => DPay::AccessDeniedError,
      "not_found_error" => DPay::NotFoundError,
      "invalid_request_error" => DPay::InvalidRequestError,
      "rate_limit_error" => DPay::RateLimitError,
      "api_server_error" => DPay::ApiServerError,
      "payment_rejected_error" => DPay::PaymentRejectedError,
      "signature_verification_error" => DPay::SignatureVerificationError
    }
  end
  let(:derived) do
    {
      "is_final" => :final?, "is_succeeded" => :succeeded?, "is_failed" => :failed?, "is_pending" => :pending?,
      "is_idempotent_replay" => :idempotent_replay?, "is_paid" => :paid?,
      "is_inline_processing" => :internal_processing?, "is_simulated" => :simulated?, "is_complete" => :complete?,
      "has_more" => :has_more?, "redirect_url" => :redirect_url
    }
  end
  let(:transport) { DPay::Testing::MockHttpClient.new }
  let(:client) { DPay::ConnectClient.new(api_key: ConnectVectors.api_key, http_client: transport) }

  def queue(response)
    transport.queue_text(response["status"], response["raw_body"] || JSON.generate(response["body"]),
                         response["headers"])
  end

  def expect_request(expected, request)
    uri = URI.parse(request.url)

    expect([request.method, uri.scheme, uri.host, uri.path])
      .to eq([expected["method"], "https", expected["host"], expected["path"]])
    expect(URI.decode_www_form(uri.query.to_s).to_h).to eq(expected["query"])
    expect(request.url).not_to end_with("?")
    expect(request.headers).to include("Authorization" => "Bearer #{ConnectVectors.api_key}",
                                       "Accept" => "application/json")
    expect(request.headers.slice("On-Behalf-Of", "Idempotency-Key")).to eq(expected["headers"])
    expect_body(expected, request)
  end

  def expect_body(expected, request)
    expect(request.headers["Content-Type"]).to eq(expected["body"].nil? ? nil : "application/json")
    # eql? tells 5 from 5.0, and Hash from Array ({} from [])
    expect(request.body.nil? ? nil : JSON.parse(request.body)).to eql(expected["body"])
  end

  def expect_error(expected, error, error_class)
    expect(error).to be_an_instance_of(error_class)
    expect(error.full_message).not_to include(ConnectVectors.api_key)
    return if error_class == DPay::InvalidArgumentError

    readers = {
      "status" => :http_status, "code" => :error_code, "message" => :message, "fields" => :field_errors,
      "transaction_id" => :transaction_id, "retry_after" => :retry_after, "is_idempotent_replay" => :idempotent_replay?
    }
    expected.except("class").each do |key, value|
      expect(error.public_send(readers.fetch(key))).to eql(value), key
    end
  end

  def expect_result(expected, result)
    actual = ConnectModels.to_api(result)
    wrapper = expected.keys.first if result.is_a?(Array) && expected.is_a?(Hash)
    actual = { wrapper => actual } if %w[data invitations].include?(wrapper)

    expect(ConnectVectors.difference(expected, actual)).to be_nil
  end

  ConnectVectors.cases.each do |vector|
    it vector["name"] do
      vector["exchanges"].each { |exchange| queue(exchange["response"]) }
      expected = vector["expect"]
      result = nil
      error = nil
      begin
        result = ConnectCall.run(client, vector["call"])
      rescue DPay::Error => e
        error = e
      end

      if expected.key?("error")
        expect_error(expected["error"], error, errors.fetch(expected["error"]["class"]))
      else
        raise error unless error.nil?

        expect_result(expected["result"], result)
        model = result.is_a?(DPay::SettlementDetails) ? result.meta : result
        (expected["derived"] || {}).each { |name, value| expect(model.public_send(derived[name])).to eql(value), name }
      end

      expect(transport.requests.size).to eq(vector["exchanges"].size)
      vector["exchanges"].zip(transport.requests) { |exchange, request| expect_request(exchange["request"], request) }
    end
  end

  it "has a case for every method" do
    covered = ConnectVectors.cases.map do |vector|
      "#{ConnectCall.name(vector["call"]["service"])}.#{ConnectCall.name(vector["call"]["method"])}"
    end
    methods = (DPay::ConnectClient.public_instance_methods(false) - [:config]).flat_map do |service|
      client.public_send(service).class.public_instance_methods(false).map { |method| "#{service}.#{method}" }
    end

    expect(covered.uniq).to match_array(methods)
  end

  # A reader missing in the map would never be compared with the vectors.
  it "maps every reader of every Connect model" do
    models = DPay.constants.map { |name| DPay.const_get(name) }.select do |model|
      model.is_a?(Class) && model.method_defined?(:raw) &&
        model.instance_method(:initialize).source_location.first.include?("/lib/dpay/connect/")
    end

    expect(models.size).to be > 25
    models.each do |model|
      readers = (model.public_instance_methods - Object.public_instance_methods - derived.values - [:raw])

      expect(readers - ConnectModels::READERS.fetch(model).values).to eq([]), model.name
    end
  end

  it "accepts every valid API key and rejects every invalid one without repeating it" do
    keys = ConnectVectors.data["api_keys"]

    keys["valid"].each { |key| expect(DPay::ConnectClient.new(api_key: key)).to be_a(DPay::ConnectClient) }
    keys["invalid"].each do |key|
      expect { DPay::ConnectClient.new(api_key: key) }.to raise_error(DPay::InvalidArgumentError) { |error|
        expect(error.full_message).not_to include(key) unless key.empty?
      }
    end
  end

  it "lists the event types" do
    types = ConnectVectors.webhooks["event_types"]

    expect(DPay::WebhookEventType::PARTNER).to eq(types["partner"])
    expect(DPay::WebhookEventType::MERCHANT).to eq(types["merchant"])
  end

  ConnectVectors.webhooks["deliveries"].each do |delivery|
    it "webhook #{delivery["name"]}" do
      expected = delivery["expect"]
      construct = lambda do
        DPay::WebhookVerifier.construct_event(delivery["raw_body"], delivery["headers"], delivery["secrets"], 300,
                                              ConnectVectors.webhooks["now"])
      end

      if expected.key?("error")
        expect(&construct).to raise_error(errors.fetch(expected["error"]["class"]))
      else
        event = construct.call
        expect(event).to have_attributes(id: expected["id"], type: expected["type"], livemode?: expected["livemode"],
                                         service: expected["service"], merchant_ref: expected["merchant_ref"],
                                         object_type: expected["object_type"])

        others = ConnectModels::EVENT_OBJECTS.keys - [expected["object_type"]]
        expect(others.map { |name| event.public_send(name) }).to all(be_nil)

        object = event.public_send(expected["object_type"])
        actual = ConnectModels::EVENT_OBJECTS.fetch(expected["object_type"]).transform_values do |reader|
          value = object.public_send(reader)
          value.is_a?(DPay::Money) ? value.minor : value
        end
        expect(ConnectVectors.difference(expected["object"], actual, "object")).to be_nil
        expect(object.raw).to eq(event.object)
      end
    end
  end
end
