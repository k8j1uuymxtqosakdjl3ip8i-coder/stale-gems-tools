# frozen_string_literal: true

require_relative 'stale_gems/version'
require_relative 'stale_gems/gem_info_fetcher'
require_relative 'stale_gems/analyzer'
require_relative 'stale_gems/cli'

module StaleGems
  class Error < StandardError; end
end
