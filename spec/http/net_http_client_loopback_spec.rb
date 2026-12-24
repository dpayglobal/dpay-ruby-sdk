# frozen_string_literal: true

require "json"
require "socket"

# Sends real requests to a server on the loopback interface, which returns what it received.
RSpec.describe DPay::HTTP::NetHTTPClient do
  subject(:client) { described_class.new(5) }

  let(:server) { TCPServer.new("127.0.0.1", 0) }
  let(:url) { "http://127.0.0.1:#{server.addr[1]}/api/x?page=2" }

  after { server.close }

  def read_request(socket)
    method, path = socket.gets.split
    headers = {}
    while (line = socket.gets.chomp) != ""
      name, value = line.split(": ", 2)
      headers[name.downcase] = value
    end
    { "method" => method, "path" => path, "on_behalf_of" => headers["on-behalf-of"],
      "content_type" => headers["content-type"], "body" => socket.read(headers["content-length"].to_i) }
  end

  def echo_once
    Thread.new do
      socket = server.accept
      body = JSON.generate(read_request(socket))
      socket.write("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nIdempotent-Replay: true\r\n" \
                   "Content-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}")
      socket.close
    end
  end

  [["GET", nil], ["POST", '{"a":1}'], ["PATCH", '{"a":1}'], ["DELETE", nil]].each do |method, body|
    it "sends #{method} with its headers and body" do
      server_thread = echo_once
      headers = { "On-Behalf-Of" => "seller-1" }
      headers["Content-Type"] = "application/json" unless body.nil?

      response = client.request(DPay::HTTP::Request.new(method, url, headers, body))
      server_thread.join

      expect(response.status).to eq(200)
      expect(response.header("idempotent-replay")).to eq("true")
      expect(JSON.parse(response.body)).to eq(
        "method" => method, "path" => "/api/x?page=2", "on_behalf_of" => "seller-1",
        "content_type" => headers["Content-Type"], "body" => body.to_s
      )
    end
  end

  # Net::HTTP repeats GET, PUT and DELETE by default when the connection breaks.
  it "does not repeat a request after a network error" do
    accepted = 0
    server_thread = Thread.new do
      loop do
        socket = server.accept
        accepted += 1
        read_request(socket)
        socket.close
      end
    end

    expect { client.request(DPay::HTTP::Request.new("DELETE", url)) }.to raise_error(DPay::TransportError)
    server_thread.kill.join
    expect(accepted).to eq(1)
  end
end
