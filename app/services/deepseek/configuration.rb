module Deepseek
  class Configuration
    DEFAULT_MODEL = "deepseek-v4-flash"

    class << self
      def api_key
        new.api_key
      end

      def model
        new.model
      end
    end

    def initialize(credentials: Rails.application.credentials)
      @credentials = credentials
    end

    def api_key
      settings[:api_key].to_s.presence
    end

    def model
      settings[:model].to_s.presence || DEFAULT_MODEL
    end

    private

    attr_reader :credentials

    def settings
      (credentials.deepseek || {}).with_indifferent_access
    end
  end
end
