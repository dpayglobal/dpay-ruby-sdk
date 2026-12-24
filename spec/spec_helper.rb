# frozen_string_literal: true

require "dpay"

require_relative "support/golden"
require_relative "support/api_vectors"
require_relative "support/connect_vectors"
require_relative "support/connect_call"
require_relative "support/connect_models"

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed

  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end
end
