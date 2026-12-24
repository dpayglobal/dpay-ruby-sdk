# frozen_string_literal: true

require "dpay/testing"

RSpec.describe "Connect requests" do
  let(:request) do
    DPay::RegisterPaymentRequest.create(
      DPay::Money.pln(10_000), DPay::TransactionType::TRANSFERS,
      DPay::ReturnUrls.new("https://shop.example/ok", "https://shop.example/fail", "https://shop.example/ipn")
    )
  end
  let(:transport) { DPay::Testing::MockHttpClient.new }

  it "builds a body with the fee and without service and checksum" do
    fee = DPay::ConnectFee.create(DPay::Money.pln(500))
                          .with_allocation("item-1", DPay::Money.pln(6000), DPay::Money.pln(300))
                          .with_allocation("item-2", DPay::Money.pln(4000), DPay::Money.pln(200))
    body = request.with_connect_fee(fee).to_connect_body

    expect(body).not_to include("service", "checksum")
    expect(body["value"]).to eq("100.00")
    expect(body["connect"]).to eq(
      "fee_amount_minor" => 500,
      "fee_allocation" => [
        { "item_ref" => "item-1", "paid_amount_minor" => 6000, "fee_gross_minor" => 300 },
        { "item_ref" => "item-2", "paid_amount_minor" => 4000, "fee_gross_minor" => 200 }
      ]
    )
  end

  it "sends a zero fee" do
    expect(DPay::ConnectFee.create(DPay::Money.pln(0)).to_h).to eq({ "fee_amount_minor" => 0 })
    expect(DPay::ConnectFee.create.to_h).to eq({})
  end

  it "is rejected by the merchant client when it has a fee" do
    client = DPay::Client.new(service: "MyShop", secret_hash: "secret123", http_client: transport)

    expect { client.payments.register(request.with_connect_fee(DPay::ConnectFee.create(DPay::Money.pln(500)))) }
      .to raise_error(DPay::InvalidArgumentError, "A Connect fee can be used only with DPay::ConnectClient")
    expect(transport.requests).to be_empty
  end

  it "does not change the merchant body" do
    expect(request.to_body("MyShop").to_a).to eq([%w[service MyShop]] + request.to_connect_body.to_a)
  end

  it "rejects a foreign currency" do
    eur = DPay::Money.of(100, DPay::Currency::EUR)
    pln = DPay::Money.pln(1)

    [
      -> { DPay::ConnectFee.create(eur) },
      -> { DPay::ConnectFee.create.with_allocation("item-1", eur, pln) },
      -> { DPay::ConnectFee.create.with_allocation("item-1", pln, eur) },
      -> { DPay::ConnectRefundRequest.create("tx", eur) },
      -> { DPay::ConnectRefundRequest.create("tx").with_item_refund("item-1", eur) }
    ].each { |call| expect(&call).to raise_error(DPay::InvalidArgumentError, /must be in PLN/) }
  end

  it "builds a refund" do
    expect(DPay::ConnectRefundRequest.create("tx").to_h).to eq({ "transaction_id" => "tx" })
    expect(DPay::ConnectRefundRequest.create("tx", DPay::Money.pln(2550)).with_reason("Zwrot towaru")
                                     .with_item_refund("item-1", DPay::Money.pln(2550)).to_h).to eq(
                                       "transaction_id" => "tx",
                                       "value" => "25.50",
                                       "reason" => "Zwrot towaru",
                                       "item_refunds" => [{ "item_ref" => "item-1", "amount_minor" => 2550 }]
                                     )
  end

  it "encodes the contents of a document" do
    document = DPay::DocumentUpload.create(document_type: DPay::DocumentUpload::TYPE_KRS, subject: "company",
                                           filename: "krs.pdf", contents: "%PDF\0")
    regulated = DPay::DocumentUpload.regulated(document_id: 7, filename: "licence.pdf", contents: "%PDF" * 50)

    expect(document.to_h).to eq("document_type" => "krs", "subject" => "company", "filename" => "krs.pdf",
                                "content_base64" => "JVBERgA=")
    expect(regulated.to_h).to include("document_id" => 7, "filename" => "licence.pdf")
    expect(regulated.to_h["content_base64"]).not_to include("\n")
    expect { DPay::DocumentUpload.regulated(document_id: 7, filename: "licence.pdf", contents: nil) }
      .to raise_error(DPay::InvalidArgumentError, "Document contents must be a String")
  end

  # Not listed in the expectations of connect_vectors.json.
  it "reads the next step from the result of finalize" do
    client = DPay::ConnectClient.new(api_key: "dp_test_ExampleKeyExampleKeyExampleKey000001", http_client: transport)
    transport.queue_json(200, { "ref" => "seller-1", "missing" => [],
                                "next_action" => { "type" => "continue_onboarding",
                                                   "url" => "https://dpay.example/x" } })
    transport.queue_json(200, { "ref" => "seller-1", "missing" => [], "next_action" => nil })

    expect(client.onboarding.finalize("seller-1").next_action).to have_attributes(
      type: DPay::NextAction::TYPE_CONTINUE_ONBOARDING, url: "https://dpay.example/x"
    )
    expect(client.onboarding.finalize("seller-1").next_action).to be_nil
  end

  it "takes data with Symbol or String keys and rejects anything else" do
    client = DPay::ConnectClient.new(api_key: "dp_test_ExampleKeyExampleKeyExampleKey000001", http_client: transport)
    transport.queue_json(201, { "ref" => "seller-1" })
    client.onboarding.create({ partner_external_ref: "seller-1", "email" => nil })

    expect(transport.last_request_body).to eq({ "partner_external_ref" => "seller-1", "email" => nil })
    expect { client.onboarding.update_company("seller-1", nil) }
      .to raise_error(DPay::InvalidArgumentError, "data must be a Hash")
  end
end
