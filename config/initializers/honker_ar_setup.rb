# frozen_string_literal: true

# Honker 0.4.0 Railtie may call Honker.bootstrap(AR) without load_extension first
# ("no such function: honker_bootstrap"). Load the extension before bootstrap.
# Safe no-op when honker is not installed. See sunfang3/litestack docs/HONKER.md.

begin
  gem "honker"
  require "honker"

  module Honker
    class << self
      alias_method :__plexy_bootstrap_raw, :bootstrap unless method_defined?(:__plexy_bootstrap_raw)

      def bootstrap(sqlite_conn)
        raw = if sqlite_conn.respond_to?(:raw_connection)
          sqlite_conn.raw_connection
        else
          sqlite_conn
        end
        begin
          load_extension(raw)
        rescue Honker::Error, SQLite3::Exception
          # Already loaded on this connection.
        end
        __plexy_bootstrap_raw(raw)
      end
    end
  end
rescue LoadError
  # optional peer
end
