# frozen_string_literal: true

require 'simplecov'
SimpleCov.start do
  add_filter '/test/'
  add_filter '/vendor/'
  minimum_coverage 90
end

$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
require 'stale_gems'
require 'minitest/autorun'
require 'webmock/minitest'
