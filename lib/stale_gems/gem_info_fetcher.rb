# frozen_string_literal: true

require 'open-uri'
require 'json'

module StaleGems
  # RubyGems APIからgem情報を取得するクラス
  class GemInfoFetcher
    RUBYGEMS_API_BASE = 'https://rubygems.org/api/v1/gems'

    def initialize(open_timeout: 5, read_timeout: 10)
      @open_timeout = open_timeout
      @read_timeout = read_timeout
    end

    def fetch(gem_name)
      url = "#{RUBYGEMS_API_BASE}/#{URI.encode_www_form_component(gem_name)}.json"
      options = {
        open_timeout: @open_timeout,
        read_timeout: @read_timeout
      }

      # rubocop:disable Security/Open -- URI.openはKernel#openと異なりシェルコマンドを実行しない
      body = URI.open(url, **options).read
      # rubocop:enable Security/Open
      JSON.parse(body)
    rescue OpenURI::HTTPError, Timeout::Error, SocketError, JSON::ParserError
      nil
    end
  end
end
