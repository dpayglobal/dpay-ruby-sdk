# frozen_string_literal: true

module DPay
  # One page of a cursor list (onboardings, merchants, transactions, settlements), newest first.
  class CursorPage
    # next_cursor: pass it as "cursor" of the next call; nil on the last page.
    attr_reader :items, :next_cursor, :raw

    # model: class of the items.
    def self.from_api(response, model)
      new(response, model)
    end

    # Yields the items of all pages, from the page at the cursor on. The block returns the page at a cursor and is
    # called again only when the items of the previous page have been consumed.
    # @api private
    def self.each_item(cursor, consumer)
      loop do
        page = yield(cursor)
        page.items.each(&consumer)
        cursor = page.next_cursor
        break if cursor.nil?
      end

      nil
    end

    def initialize(response, model)
      @raw = response
      @items = Internal::ObjectFields.models(response, "data", model)
      next_cursor = response["next_cursor"]
      @next_cursor = next_cursor.is_a?(String) && !next_cursor.empty? ? next_cursor : nil
      freeze
    end

    def has_more? # rubocop:disable Naming/PredicatePrefix
      !@next_cursor.nil?
    end
  end
end
