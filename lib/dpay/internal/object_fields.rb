# frozen_string_literal: true

module DPay
  module Internal
    # Readers shared by the webhook object models, payout models and Connect models.
    module ObjectFields
      module_function

      # String, or an Integer as its decimal string; nil otherwise.
      def string(data, key)
        value = data[key]
        value.is_a?(String) || value.is_a?(Integer) ? value.to_s : nil
      end

      def integer_or_nil(data, key)
        value = data[key]
        value.is_a?(Integer) ? value : nil
      end

      def hash_or_nil(data, key)
        value = data[key]
        value.is_a?(Hash) ? value : nil
      end

      # Currency code of the object, PLN when missing or invalid.
      def currency(data, key = "currency")
        value = data[key]
        value.is_a?(String) && Currency.valid?(value) ? value : Currency::PLN
      end

      # Amount in minor units (an Integer in the payload); 0 when missing.
      def money(data, key, currency)
        minor = data[key]
        Money.of(minor.is_a?(Integer) ? minor : 0, currency)
      end

      # True only for the JSON value true.
      def boolean(data, key) # rubocop:disable Naming/PredicateMethod
        data[key] == true
      end

      def boolean_or_nil(data, key)
        value = data[key]
        [true, false].include?(value) ? value : nil
      end

      def strings(data, key)
        value = data[key]
        value.is_a?(Array) ? value.grep(String) : []
      end

      # Models of the objects listed under the key.
      def models(data, key, model)
        Coerce.list(data[key]).map { |item| model.from_api(item) }.freeze
      end

      # Model of the object under the key; nil when there is none.
      def model_or_nil(data, key, model)
        value = data[key]
        value.is_a?(Hash) ? model.from_api(value) : nil
      end

      # Amount sent as a JSON number in major units, in the currency of the same object; 0 when missing.
      def decimal(data, key)
        Coerce.money(data[key], currency(data))
      end

      # Decimal amount in major units, as a String. The API sends it as a string, but not under every condition - a JSON
      # number is written with 2 decimal places. "0.00" when missing.
      def decimal_string(data, key)
        value = data[key]
        return format("%.2f", value) if value.is_a?(Integer) || value.is_a?(Float)

        value.is_a?(String) && !value.empty? ? value : "0.00"
      end
    end
  end
end
