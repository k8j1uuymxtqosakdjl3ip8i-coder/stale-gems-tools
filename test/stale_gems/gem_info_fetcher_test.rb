# frozen_string_literal: true

require 'test_helper'

class GemInfoFetcherTest < Minitest::Test
  def setup
    @fetcher = StaleGems::GemInfoFetcher.new
  end

  def test_fetch_returns_gem_info
    gem_info = {
      'name' => 'rails',
      'version' => '7.1.0',
      'version_created_at' => '2023-10-05T00:00:00.000Z'
    }

    stub_request(:get, 'https://rubygems.org/api/v1/gems/rails.json')
      .to_return(status: 200, body: gem_info.to_json, headers: { 'Content-Type' => 'application/json' })

    result = @fetcher.fetch('rails')

    assert_equal 'rails', result['name']
    assert_equal '7.1.0', result['version']
  end

  def test_fetch_with_special_characters_in_gem_name
    gem_info = { 'name' => 'aws-sdk-s3', 'version' => '1.0.0' }

    stub_request(:get, 'https://rubygems.org/api/v1/gems/aws-sdk-s3.json')
      .to_return(status: 200, body: gem_info.to_json, headers: { 'Content-Type' => 'application/json' })

    result = @fetcher.fetch('aws-sdk-s3')

    assert_equal 'aws-sdk-s3', result['name']
  end

  def test_fetch_returns_nil_on_http_error
    stub_request(:get, 'https://rubygems.org/api/v1/gems/nonexistent.json')
      .to_return(status: 404, body: 'Not Found')

    result = @fetcher.fetch('nonexistent')

    assert_nil result
  end

  def test_fetch_returns_nil_on_timeout
    stub_request(:get, 'https://rubygems.org/api/v1/gems/slow-gem.json')
      .to_timeout

    result = @fetcher.fetch('slow-gem')

    assert_nil result
  end

  def test_fetch_returns_nil_on_invalid_json
    stub_request(:get, 'https://rubygems.org/api/v1/gems/broken.json')
      .to_return(status: 200, body: 'invalid json', headers: { 'Content-Type' => 'application/json' })

    result = @fetcher.fetch('broken')

    assert_nil result
  end

  def test_fetch_returns_nil_on_socket_error
    stub_request(:get, 'https://rubygems.org/api/v1/gems/network-error.json')
      .to_raise(SocketError)

    result = @fetcher.fetch('network-error')

    assert_nil result
  end

  def test_custom_timeout_options
    fetcher = StaleGems::GemInfoFetcher.new(open_timeout: 10, read_timeout: 20)
    gem_info = { 'name' => 'test-gem', 'version' => '1.0.0' }

    stub_request(:get, 'https://rubygems.org/api/v1/gems/test-gem.json')
      .to_return(status: 200, body: gem_info.to_json, headers: { 'Content-Type' => 'application/json' })

    result = fetcher.fetch('test-gem')

    assert_equal 'test-gem', result['name']
  end
end
