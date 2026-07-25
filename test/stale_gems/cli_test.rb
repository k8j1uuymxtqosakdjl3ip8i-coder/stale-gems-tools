# frozen_string_literal: true

require 'test_helper'
require 'tempfile'
require 'stringio'
require 'ostruct'

class CLITest < Minitest::Test
  def setup
    @lockfile_content = <<~LOCKFILE
      GEM
        remote: https://rubygems.org/
        specs:
          rake (13.0.6)

      PLATFORMS
        ruby

      DEPENDENCIES
        rake (~> 13.0)

      BUNDLED WITH
        2.4.0
    LOCKFILE

    @gemfile_content = <<~GEMFILE
      source 'https://rubygems.org'
      gem 'rake', '~> 13.0'
    GEMFILE

    stub_rubygems_api
  end

  def test_run_outputs_table_format_by_default
    with_temp_files do |lockfile, gemfile|
      Dir.chdir(File.dirname(lockfile.path)) do
        File.write('Gemfile.lock', @lockfile_content)
        File.write('Gemfile', @gemfile_content)

        output = capture_stdout do
          cli = StaleGems::CLI.new([])
          cli.run
        end

        assert_match(/Gem Name/, output)
        assert_match(/rake/, output)
        assert_match(/13\.0\.6/, output)
        assert_match(/rubygems\.org/, output)
      end
    end
  end

  def test_run_outputs_csv_format_with_option
    with_temp_files do |lockfile, gemfile|
      Dir.chdir(File.dirname(lockfile.path)) do
        File.write('Gemfile.lock', @lockfile_content)
        File.write('Gemfile', @gemfile_content)

        output = capture_stdout do
          cli = StaleGems::CLI.new(['-f', 'csv'])
          cli.run
        end

        assert_match(/gem_name,installed_version,latest_version/, output)
        assert_match(/rake,13\.0\.6/, output)
      end
    end
  end

  def test_run_outputs_csv_format_with_long_option
    with_temp_files do |lockfile, gemfile|
      Dir.chdir(File.dirname(lockfile.path)) do
        File.write('Gemfile.lock', @lockfile_content)
        File.write('Gemfile', @gemfile_content)

        output = capture_stdout do
          cli = StaleGems::CLI.new(['--format', 'csv'])
          cli.run
        end

        assert_match(/gem_name/, output)
      end
    end
  end

  def test_version_option_shows_version
    output = capture_stdout do
      cli = StaleGems::CLI.new(['-v'])
      assert_raises(SystemExit) { cli.run }
    end

    assert_match(/stale-gems #{StaleGems::VERSION}/, output)
  end

  def test_help_option_shows_help
    output = capture_stdout do
      cli = StaleGems::CLI.new(['-h'])
      assert_raises(SystemExit) { cli.run }
    end

    assert_match(/Usage: stale-gems/, output)
    assert_match(/--format FORMAT/, output)
    assert_match(/--version/, output)
    assert_match(/--help/, output)
  end

  def test_run_handles_error_gracefully
    Dir.mktmpdir do |dir|
      Dir.chdir(dir) do
        stderr_output = capture_stderr do
          cli = StaleGems::CLI.new([])
          assert_raises(SystemExit) { cli.run }
        end

        assert_match(/Error:.*Gemfile\.lock not found/, stderr_output)
      end
    end
  end

  def test_csv_output_includes_all_columns
    with_temp_files do |lockfile, gemfile|
      Dir.chdir(File.dirname(lockfile.path)) do
        File.write('Gemfile.lock', @lockfile_content)
        File.write('Gemfile', @gemfile_content)

        output = capture_stdout do
          cli = StaleGems::CLI.new(['-f', 'csv'])
          cli.run
        end

        lines = output.split("\n")
        header = lines.first

        assert_includes header, 'gem_name'
        assert_includes header, 'installed_version'
        assert_includes header, 'latest_version'
        assert_includes header, 'last_updated'
        assert_includes header, 'outdated'
        assert_includes header, 'source'
        assert_includes header, 'url'
      end
    end
  end

  def test_table_output_format
    with_temp_files do |lockfile, gemfile|
      Dir.chdir(File.dirname(lockfile.path)) do
        File.write('Gemfile.lock', @lockfile_content)
        File.write('Gemfile', @gemfile_content)

        output = capture_stdout do
          cli = StaleGems::CLI.new([])
          cli.run
        end

        assert_match(/^-+$/, output)
        assert_match(/Version/, output)
        assert_match(/Source/, output)
        assert_match(/Last Updated/, output)
        assert_match(/URL/, output)
      end
    end
  end

  private

  def with_temp_files
    Dir.mktmpdir do |dir|
      lockfile = File.join(dir, 'Gemfile.lock')
      gemfile = File.join(dir, 'Gemfile')

      yield OpenStruct.new(path: lockfile), OpenStruct.new(path: gemfile)
    end
  end

  def stub_rubygems_api
    stub_request(:get, 'https://rubygems.org/api/v1/gems/rake.json')
      .to_return(status: 200, body: {
        'name' => 'rake',
        'version' => '13.0.6',
        'version_created_at' => '2023-01-15T00:00:00.000Z'
      }.to_json)
  end

  def capture_stdout
    original = $stdout
    $stdout = StringIO.new
    yield
    $stdout.string
  ensure
    $stdout = original
  end

  def capture_stderr
    original = $stderr
    $stderr = StringIO.new
    yield
    $stderr.string
  ensure
    $stderr = original
  end
end
