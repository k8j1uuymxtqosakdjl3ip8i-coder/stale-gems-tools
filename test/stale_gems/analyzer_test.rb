# frozen_string_literal: true

require 'test_helper'
require 'tempfile'

class AnalyzerTest < Minitest::Test
  def setup
    @lockfile_content = <<~LOCKFILE
      GEM
        remote: https://rubygems.org/
        specs:
          rake (13.0.6)
          minitest (5.18.0)

      PLATFORMS
        ruby

      DEPENDENCIES
        rake (~> 13.0)
        minitest (~> 5.0)

      BUNDLED WITH
        2.4.0
    LOCKFILE

    @gemfile_content = <<~GEMFILE
      source 'https://rubygems.org'
      gem 'rake', '~> 13.0'
      gem 'minitest', '~> 5.0'
    GEMFILE
  end

  def test_analyze_returns_gem_data_sorted_by_updated_at
    with_temp_files do |lockfile, gemfile|
      stub_rubygems_api

      analyzer = StaleGems::Analyzer.new(lockfile_path: lockfile.path, gemfile_path: gemfile.path)
      result = analyzer.analyze

      assert_equal 2, result.length
      assert result[0].updated_at <= result[1].updated_at if result[0].updated_at && result[1].updated_at
    end
  end

  def test_analyze_identifies_direct_dependencies
    with_temp_files do |lockfile, gemfile|
      stub_rubygems_api

      analyzer = StaleGems::Analyzer.new(lockfile_path: lockfile.path, gemfile_path: gemfile.path)
      result = analyzer.analyze

      rake_gem = result.find { |g| g.name == 'rake' }
      assert_equal 'direct', rake_gem.source
    end
  end

  def test_analyze_includes_rubygems_url
    with_temp_files do |lockfile, gemfile|
      stub_rubygems_api

      analyzer = StaleGems::Analyzer.new(lockfile_path: lockfile.path, gemfile_path: gemfile.path)
      result = analyzer.analyze

      rake_gem = result.find { |g| g.name == 'rake' }
      assert_equal 'https://rubygems.org/gems/rake', rake_gem.url
    end
  end

  def test_analyze_handles_outdated_gems
    with_temp_files do |lockfile, gemfile|
      stub_request(:get, 'https://rubygems.org/api/v1/gems/rake.json')
        .to_return(status: 200, body: {
          'name' => 'rake',
          'version' => '13.1.0',
          'version_created_at' => '2023-01-15T00:00:00.000Z'
        }.to_json)

      stub_request(:get, 'https://rubygems.org/api/v1/gems/minitest.json')
        .to_return(status: 200, body: {
          'name' => 'minitest',
          'version' => '5.18.0',
          'version_created_at' => '2023-06-01T00:00:00.000Z'
        }.to_json)

      analyzer = StaleGems::Analyzer.new(lockfile_path: lockfile.path, gemfile_path: gemfile.path)
      result = analyzer.analyze

      rake_gem = result.find { |g| g.name == 'rake' }
      minitest_gem = result.find { |g| g.name == 'minitest' }

      assert_equal 'yes', rake_gem.outdated
      assert_equal 'no', minitest_gem.outdated
    end
  end

  def test_analyze_handles_api_failure_gracefully
    with_temp_files do |lockfile, gemfile|
      stub_request(:get, %r{rubygems\.org/api/v1/gems/.*\.json})
        .to_return(status: 500)

      analyzer = StaleGems::Analyzer.new(lockfile_path: lockfile.path, gemfile_path: gemfile.path)
      result = analyzer.analyze

      assert_equal 2, result.length
      rake_gem = result.find { |g| g.name == 'rake' }
      assert_equal 'N/A', rake_gem.latest_version
      assert_equal 'unknown', rake_gem.outdated
      assert_nil rake_gem.updated_at
    end
  end

  def test_analyze_raises_error_when_lockfile_not_found
    analyzer = StaleGems::Analyzer.new(lockfile_path: '/nonexistent/Gemfile.lock')

    error = assert_raises(StaleGems::Error) do
      analyzer.analyze
    end

    assert_match(/Gemfile\.lock not found/, error.message)
  end

  def test_analyze_handles_missing_gemfile
    lockfile = Tempfile.new(['Gemfile', '.lock'])
    lockfile.write(@lockfile_content)
    lockfile.close

    stub_rubygems_api

    analyzer = StaleGems::Analyzer.new(lockfile_path: lockfile.path, gemfile_path: '/nonexistent/Gemfile')
    result = analyzer.analyze

    assert_equal 2, result.length
    result.each { |gem| assert_equal 'dependency', gem.source }
  ensure
    lockfile&.unlink
  end

  def test_analyze_handles_invalid_date_format
    with_temp_files do |lockfile, gemfile|
      stub_request(:get, 'https://rubygems.org/api/v1/gems/rake.json')
        .to_return(status: 200, body: {
          'name' => 'rake',
          'version' => '13.0.6',
          'version_created_at' => 'invalid-date'
        }.to_json)

      stub_request(:get, 'https://rubygems.org/api/v1/gems/minitest.json')
        .to_return(status: 200, body: {
          'name' => 'minitest',
          'version' => '5.18.0',
          'version_created_at' => '2023-06-01T00:00:00.000Z'
        }.to_json)

      analyzer = StaleGems::Analyzer.new(lockfile_path: lockfile.path, gemfile_path: gemfile.path)
      result = analyzer.analyze

      rake_gem = result.find { |g| g.name == 'rake' }
      assert_nil rake_gem.updated_at
    end
  end

  def test_gem_data_struct_attributes
    gem_data = StaleGems::Analyzer::GemData.new(
      name: 'test-gem',
      installed_version: '1.0.0',
      latest_version: '2.0.0',
      updated_at: Date.new(2023, 1, 1),
      outdated: 'yes',
      source: 'direct',
      url: 'https://rubygems.org/gems/test-gem'
    )

    assert_equal 'test-gem', gem_data.name
    assert_equal '1.0.0', gem_data.installed_version
    assert_equal '2.0.0', gem_data.latest_version
    assert_equal Date.new(2023, 1, 1), gem_data.updated_at
    assert_equal 'yes', gem_data.outdated
    assert_equal 'direct', gem_data.source
    assert_equal 'https://rubygems.org/gems/test-gem', gem_data.url
  end

  private

  def with_temp_files
    lockfile = Tempfile.new(['Gemfile', '.lock'])
    gemfile = Tempfile.new('Gemfile')

    lockfile.write(@lockfile_content)
    lockfile.close

    gemfile.write(@gemfile_content)
    gemfile.close

    yield lockfile, gemfile
  ensure
    lockfile&.unlink
    gemfile&.unlink
  end

  def stub_rubygems_api
    stub_request(:get, 'https://rubygems.org/api/v1/gems/rake.json')
      .to_return(status: 200, body: {
        'name' => 'rake',
        'version' => '13.0.6',
        'version_created_at' => '2023-01-15T00:00:00.000Z'
      }.to_json)

    stub_request(:get, 'https://rubygems.org/api/v1/gems/minitest.json')
      .to_return(status: 200, body: {
        'name' => 'minitest',
        'version' => '5.18.0',
        'version_created_at' => '2023-06-01T00:00:00.000Z'
      }.to_json)
  end
end
