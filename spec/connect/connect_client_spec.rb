# frozen_string_literal: true

require "dpay/testing"
require "json"
require "pp"
require "yaml"

RSpec.describe DPay::ConnectClient do
  subject(:client) { described_class.new(api_key: api_key, http_client: transport) }

  let(:api_key) { "dp_test_ExampleKeyExampleKeyExampleKey000001" }
  let(:transport) { DPay::Testing::MockHttpClient.new }

  describe "configuration" do
    it "needs only the API key" do
      config = described_class.new(api_key: api_key).config

      expect(config.timeout).to eq(30)
      expect(config.http_client).to be_nil
      expect(config.base_urls.resolve(DPay::Internal::BaseUrls::PANEL)).to eq("https://panel.dpay.pl")
      expect(config.base_urls.resolve(DPay::Internal::BaseUrls::API_PAYMENTS)).to eq("https://api-payments.dpay.pl")
    end

    it "takes the timeout, the HTTP client and the base URLs" do
      config = described_class.new(api_key: api_key, timeout: 5, http_client: transport,
                                   base_urls: { panel: "https://mock.local/" }).config

      expect(config.timeout).to eq(5)
      expect(config.http_client).to be(transport)
      expect(config.base_urls.resolve(DPay::Internal::BaseUrls::PANEL)).to eq("https://mock.local")
    end

    it "rejects invalid options" do
      expect { described_class.new }.to raise_error(ArgumentError, /api_key/)
      expect { described_class.new(api_key: 123) }.to raise_error(DPay::InvalidArgumentError, /api_key must be/)
      expect { described_class.new(api_key: api_key, service: "MyShop") }.to raise_error(ArgumentError, /service/)
      expect { described_class.new(api_key: api_key, timeout: 0) }.to raise_error(DPay::InvalidArgumentError, /timeout/)
      expect { described_class.new(api_key: api_key, http_client: Object.new) }
        .to raise_error(DPay::InvalidArgumentError, /http_client/)
      expect { described_class.new(api_key: api_key, base_urls: { sandbox: "https://x.example" }) }
        .to raise_error(DPay::InvalidArgumentError, /sandbox/)
    end

    it "is not affected by a later change of the key String" do
      key = api_key.dup
      client = described_class.new(api_key: key, http_client: transport)
      key.replace("changed")
      transport.queue_json(200, { "ref" => "seller-1" })
      client.merchants.get("seller-1")

      expect(transport.last_request.headers["Authorization"]).to eq("Bearer #{api_key}")
    end
  end

  describe "secrecy of the API key" do
    {
      "inspect" => :inspect.to_proc,
      "to_s" => :to_s.to_proc,
      "pp" => ->(object) { PP.pp(object, +"") },
      "JSON" => ->(object) { JSON.generate(object) },
      "YAML" => ->(object) { YAML.dump(object) }
    }.each do |name, dump|
      it "does not show it in #{name}" do
        transport.queue_json(200, { "data" => [], "next_cursor" => nil })
        client.merchants.list

        [client, client.config, client.config.api_key, client.merchants, transport.last_request].each do |object|
          expect(dump.call(object)).not_to include("ExampleKey")
        end
      end
    end

    it "cannot be marshalled" do
      transport.queue_json(200, { "data" => [], "next_cursor" => nil })
      client.merchants.list
      client = described_class.new(api_key: api_key)

      [client, client.config, client.config.api_key, transport.last_request].each do |object|
        expect { Marshal.dump(object) }.to raise_error(TypeError)
      end
    end

    it "does not show it in the error of an invalid key" do
      expect { described_class.new(api_key: "#{api_key}x") }.to raise_error(DPay::InvalidArgumentError) { |error|
        expect(error.full_message).not_to include("ExampleKey", "dp_test_E")
      }
    end

    it "does not show it in API errors" do
      transport.queue_json(401, { "message" => "Unauthenticated." })

      expect { client.merchants.get("seller-1") }.to raise_error(DPay::AuthenticationError) { |error|
        expect(error.full_message + error.inspect).not_to include("ExampleKey")
      }
    end

    # Error trackers record the local variables of the frames an exception passes through.
    it "does not keep it in local variables of the frames of a network error" do
      frames = []
      leaks = []
      trace = TracePoint.new(:return) do |point|
        next unless point.path.include?("/lib/dpay/")

        frames << point.method_id
        locals = point.binding.local_variables.map { |name| point.binding.local_variable_get(name).inspect }
        leaks << point.method_id if locals.any? { |value| value.include?("ExampleKey") }
      end
      failing = Object.new
      failing.define_singleton_method(:request) do |_request|
        trace.enable
        raise DPay::TransportError, "execution expired"
      end

      begin
        described_class.new(api_key: api_key, http_client: failing).merchants.get("seller-1")
      rescue DPay::TransportError => e
        error = e
      ensure
        trace.disable
      end

      expect(error).to be_a(DPay::TransportError)
      expect(frames.size).to be > 3
      expect(leaks).to be_empty
    end
  end

  describe "iteration" do
    def queue_pages
      transport.queue_json(200, { "data" => [{ "ref" => "a" }, { "ref" => "b" }], "next_cursor" => "c1" })
      transport.queue_json(200, { "data" => [{ "ref" => "c" }], "next_cursor" => nil })
    end

    it "fetches the next page only when it is needed" do
      queue_pages
      seen = []

      result = client.merchants.iterate do |merchant|
        seen << [merchant.ref, transport.requests.size]
      end

      expect(result).to be_nil
      expect(seen).to eq([["a", 1], ["b", 1], ["c", 2]])
    end

    it "returns an Enumerator without a block" do
      merchants = client.merchants.iterate(per_page: 2)

      expect(merchants).to be_a(Enumerator)
      expect(transport.requests).to be_empty

      queue_pages
      expect(merchants.first(2).map(&:ref)).to eq(%w[a b])
      expect(transport.requests.map(&:url)).to eq(["https://panel.dpay.pl/api/partner/v1/merchants?per_page=2"])
    end

    it "can be iterated for every list" do
      [
        client.onboarding.iterate, client.merchants.iterate, client.merchants.iterate_transactions("seller-1"),
        client.merchants.iterate_settlements("seller-1")
      ].each do |items|
        queue_pages
        expect(items.to_a.size).to eq(3)
      end
    end
  end
end
