# frozen_string_literal: true

require 'test_helper'

class StaleGemsTest < Minitest::Test
  def test_version_exists
    refute_nil StaleGems::VERSION
  end

  def test_error_class_exists
    assert_kind_of Class, StaleGems::Error
    assert StaleGems::Error < StandardError
  end
end
