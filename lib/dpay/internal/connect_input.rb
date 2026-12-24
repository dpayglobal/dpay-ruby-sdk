# frozen_string_literal: true

module DPay
  module Internal
    # Local checks of Connect arguments - only those where the API would answer misleadingly or not at all. Everything
    # else is validated by the API.
    module ConnectInput
      SEGMENT = /\A[A-Za-z0-9._-]+\z/
      # Removed from the path by URL normalisation - the request would reach another endpoint.
      DOT_SEGMENTS = %w[. ..].freeze
      NEW_REF_MAX = 128
      REGISTRATION_KEY = /\A[\x20-\x7E]{1,190}\z/
      OPERATION_KEY = /\A[A-Za-z0-9_.:-]{1,100}\z/

      module_function

      # Seller reference. The API accepts other characters when an onboarding is created, but cannot find such a
      # seller later.
      def ref(value, field = "ref")
        segment(value, field)
      end

      # A value placed in the URL path.
      def segment(value, field)
        return value if matches?(value, SEGMENT) && !DOT_SEGMENTS.include?(value)

        raise InvalidArgumentError, %(#{field} must be non-empty and contain only letters, digits, ".", "_" and "-")
      end

      def id(value, field = "id")
        raise InvalidArgumentError, "#{field} must be an Integer >= 1" unless value.is_a?(Integer) && value >= 1

        value.to_s
      end

      # Request data as a Hash with String keys. Values are kept as given: nil is sent as null.
      def data(value)
        raise InvalidArgumentError, "data must be a Hash" unless value.is_a?(Hash)

        value.transform_keys(&:to_s)
      end

      # Data of a new onboarding, with partner_external_ref checked.
      def new_onboarding(value)
        fields = data(value)
        reference = ref(fields["partner_external_ref"], "partner_external_ref")
        return fields if reference.length <= NEW_REF_MAX

        raise InvalidArgumentError, "partner_external_ref must be at most #{NEW_REF_MAX} characters"
      end

      # Idempotency key of a payment registration; whitespace around it is removed as the API removes it.
      def registration_key(value)
        key = value.is_a?(String) && value.ascii_only? ? PHP.trim(value) : value
        return key if matches?(key, REGISTRATION_KEY)

        raise InvalidArgumentError, "Idempotency key must be 1-190 printable ASCII characters"
      end

      # Idempotency key of a refund or a payout.
      def operation_key(value)
        return value if matches?(value, OPERATION_KEY)

        raise InvalidArgumentError,
              'Idempotency key must be 1-100 characters: letters, digits, "_", ".", ":" and "-"'
      end

      def pln(amount, field)
        return amount if amount.currency == Currency::PLN

        raise InvalidArgumentError, "#{field} must be in PLN - dpay Connect supports no other currency"
      end

      # Only ASCII strings reach the pattern: matching a string with broken encoding raises an unrelated error.
      def matches?(value, pattern)
        value.is_a?(String) && value.ascii_only? && pattern.match?(value)
      end
    end
  end
end
