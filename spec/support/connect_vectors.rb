# frozen_string_literal: true

require "json"

# Cases of dpay Connect shared by all dpay SDKs (spec/fixtures/connect_vectors.json, byte-identical everywhere; the
# format is described under "_format" in the file).
module ConnectVectors
  module_function

  def data
    @data ||= JSON.parse(File.read(File.expand_path("../fixtures/connect_vectors.json", __dir__), encoding: "UTF-8"))
  end

  def api_key
    data.fetch("api_key")
  end

  def cases
    data.fetch("cases")
  end

  def webhooks
    data.fetch("webhooks")
  end

  # Difference between the expected and the actual value as a path, nil when they match. Objects are compared by the
  # expected keys only, lists as a whole; numbers by value, everything else strictly.
  def difference(expected, actual, path = "result")
    case expected
    when Hash
      return "#{path}: #{actual.inspect} is not an object" unless actual.is_a?(Hash)

      first_difference(expected) do |key, value|
        actual.key?(key) ? difference(value, actual[key], "#{path}.#{key}") : "#{path}.#{key} is missing"
      end
    when Array
      return "#{path}: #{actual.inspect} has another length" unless actual.is_a?(Array) && actual.size == expected.size

      first_difference(expected.each_with_index) { |value, index| difference(value, actual[index], "#{path}.#{index}") }
    else
      "#{path}: expected #{expected.inspect}, got #{actual.inspect}" unless same?(expected, actual)
    end
  end

  def first_difference(items)
    items.each do |*item|
      found = yield(*item.flatten(1))
      return found unless found.nil?
    end
    nil
  end

  def same?(expected, actual)
    return expected.eql?(actual) unless expected.is_a?(Float) || actual.is_a?(Float)

    expected.is_a?(Numeric) && actual.is_a?(Numeric) && (expected - actual).abs < 0.000001
  end
end
