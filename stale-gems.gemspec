# frozen_string_literal: true

require_relative 'lib/stale_gems/version'

Gem::Specification.new do |spec|
  spec.name = 'stale-gems'
  spec.version = StaleGems::VERSION
  spec.authors = ['Naofumi Fujii']
  spec.email = ['naofumi@because-why-not.com']

  spec.summary = 'CLI tool to check last update dates of gems in your Gemfile'
  spec.description = 'Analyzes Gemfile.lock and fetches last update dates from RubyGems API'
  spec.homepage = 'https://github.com/naofumi-fujii/stale-gems'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.2.0'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = spec.homepage
  spec.metadata['changelog_uri'] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (File.expand_path(f) == __FILE__) ||
        f.start_with?(*%w[bin/ test/ spec/ features/ .git .github appveyor Gemfile])
    end
  end
  spec.bindir = 'exe'
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ['lib']

  spec.add_dependency 'bundler', '>= 2.0'
  spec.add_dependency 'csv'
end
