# frozen_string_literal: true

module DPay
  # Accounts of your sellers: balance, ledger, settlements. Needs the seller's authorization - without it the API
  # answers with AccessDeniedError.
  #
  # Cursor lists take per_page (up to 200, API default 50) and cursor (next_cursor of the previous page).
  class MerchantService
    PATH = "/merchants"

    def initialize(api)
      @api = api
    end

    # One page of sellers you onboarded (CursorPage of Merchant), newest first. Sellers linked with an existing dpay
    # account are not listed.
    def list(per_page: nil, cursor: nil)
      page(PATH, Merchant, per_page, cursor)
    end

    # Iterates over all sellers page by page, newest first. Without a block returns an Enumerator.
    def iterate(per_page: nil, cursor: nil, &block)
      return enum_for(:iterate, per_page: per_page, cursor: cursor) if block.nil?

      CursorPage.each_item(cursor, block) { |next_cursor| list(per_page: per_page, cursor: next_cursor) }
    end

    def get(ref)
      MerchantDetails.from_api(@api.get(path(ref)))
    end

    # One page of the seller's ledger (CursorPage of MerchantTransaction), newest first: payments and, for sellers you
    # onboarded, also refunds, captures and balance charges.
    def transactions(ref, per_page: nil, cursor: nil)
      page("#{path(ref)}/transactions", MerchantTransaction, per_page, cursor)
    end

    # Iterates over the whole ledger page by page, newest first. Without a block returns an Enumerator.
    def iterate_transactions(ref, per_page: nil, cursor: nil, &block)
      return enum_for(:iterate_transactions, ref, per_page: per_page, cursor: cursor) if block.nil?

      CursorPage.each_item(cursor, block) { |next_cursor| transactions(ref, per_page: per_page, cursor: next_cursor) }
    end

    # One page of settlements (CursorPage of Settlement), newest first. For a linked seller settlements, settlement and
    # account_frame raise ApiError (HTTP 409) with error_code "CONNECT_ACCOUNTING_NOT_READY".
    def settlements(ref, per_page: nil, cursor: nil)
      page("#{path(ref)}/settlements", Settlement, per_page, cursor)
    end

    # Iterates over all settlements page by page, newest first. Without a block returns an Enumerator.
    def iterate_settlements(ref, per_page: nil, cursor: nil, &block)
      return enum_for(:iterate_settlements, ref, per_page: per_page, cursor: cursor) if block.nil?

      CursorPage.each_item(cursor, block) { |next_cursor| settlements(ref, per_page: per_page, cursor: next_cursor) }
    end

    # One settlement with a page of its payments (SettlementDetails). Unlike the lists it is paged by number: page from
    # 1, per_page up to 500 (API default 100).
    def settlement(ref, id, page: nil, per_page: nil)
      SettlementDetails.from_api(
        @api.get("#{path(ref)}/settlements/#{Internal::ConnectInput.id(id)}",
                 { "page" => page, "per_page" => per_page })
      )
    end

    # Mints a new address of the embedded account view; call it each time you render the page.
    def account_frame(ref)
      AccountFrame.from_api(@api.get("#{path(ref)}/account-frame"))
    end

    private

    def page(path, model, per_page, cursor)
      CursorPage.from_api(@api.get(path, { "per_page" => per_page, "cursor" => cursor }), model)
    end

    def path(ref)
      "#{PATH}/#{Internal::ConnectInput.ref(ref)}"
    end
  end
end
