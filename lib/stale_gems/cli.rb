# frozen_string_literal: true

require 'optparse'
require 'csv'

module StaleGems
  # コマンドラインインターフェース
  class CLI
    def initialize(argv = ARGV)
      @argv = argv
      @options = { format: :table }
    end

    def run
      parse_options!
      gems = Analyzer.new.analyze

      case @options[:format]
      when :csv
        output_csv(gems)
      else
        output_table(gems)
      end
    rescue Error => e
      warn "Error: #{e.message}"
      exit 1
    end

    private

    def parse_options!
      parser = OptionParser.new do |opts|
        opts.banner = 'Usage: stale-gems [options]'

        opts.on('-f', '--format FORMAT', %w[table csv], 'Output format (table, csv)') do |format|
          @options[:format] = format.to_sym
        end

        opts.on('-v', '--version', 'Show version') do
          puts "stale-gems #{VERSION}"
          exit
        end

        opts.on('-h', '--help', 'Show help') do
          puts opts
          exit
        end
      end

      parser.parse!(@argv)
    end

    def output_table(gems)
      puts format('%-30s %-15s %-12s %-12s %s', 'Gem Name', 'Version', 'Source', 'Last Updated', 'URL')
      puts '-' * 120

      gems.each do |gem|
        updated = gem.updated_at&.to_s || 'N/A'
        puts format('%-30s %-15s %-12s %-12s %s', gem.name, gem.installed_version, gem.source, updated, gem.url)
      end
    end

    def output_csv(gems)
      csv = CSV.new($stdout)
      csv << %w[gem_name installed_version latest_version last_updated outdated source url]

      gems.each do |gem|
        updated = gem.updated_at&.to_s || 'N/A'
        csv << [gem.name, gem.installed_version, gem.latest_version, updated, gem.outdated, gem.source, gem.url]
      end
    end
  end
end
