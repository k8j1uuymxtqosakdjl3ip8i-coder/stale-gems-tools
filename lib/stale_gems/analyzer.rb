# frozen_string_literal: true

require 'bundler'
require 'date'

module StaleGems
  # Gemfile.lockを解析し、各gemの情報を収集するクラス
  class Analyzer
    GemData = Struct.new(:name, :installed_version, :latest_version, :updated_at, :outdated, :source, :url, keyword_init: true)

    def initialize(lockfile_path: 'Gemfile.lock', gemfile_path: 'Gemfile')
      @lockfile_path = lockfile_path
      @gemfile_path = gemfile_path
      @fetcher = GemInfoFetcher.new
    end

    def analyze
      validate_files!

      lockfile = Bundler::LockfileParser.new(File.read(@lockfile_path))
      direct_deps = parse_direct_dependencies

      gem_data = lockfile.specs.map do |spec|
        build_gem_data(spec, direct_deps)
      end

      gem_data.sort_by { |d| d.updated_at || Date.new(9999, 12, 31) }
    end

    private

    def validate_files!
      raise Error, "Gemfile.lock not found: #{@lockfile_path}" unless File.exist?(@lockfile_path)
    end

    def parse_direct_dependencies
      return Set.new unless File.exist?(@gemfile_path)

      definition = Bundler::Definition.build(@gemfile_path, @lockfile_path, nil)
      definition.dependencies.to_set(&:name)
    rescue Bundler::GemfileNotFound
      Set.new
    end

    def build_gem_data(spec, direct_deps)
      gem_info = @fetcher.fetch(spec.name)
      latest_version = gem_info&.dig('version')
      updated_at = parse_date(gem_info&.dig('version_created_at'))
      outdated = determine_outdated_status(spec.version.to_s, latest_version)
      source = direct_deps.include?(spec.name) ? 'direct' : 'dependency'

      GemData.new(
        name: spec.name,
        installed_version: spec.version.to_s,
        latest_version: latest_version || 'N/A',
        updated_at: updated_at,
        outdated: outdated,
        source: source,
        url: "https://rubygems.org/gems/#{spec.name}"
      )
    end

    def parse_date(date_string)
      return nil unless date_string

      Date.parse(date_string)
    rescue ArgumentError
      nil
    end

    def determine_outdated_status(installed, latest)
      return 'unknown' unless latest

      installed == latest ? 'no' : 'yes'
    end
  end
end
