require "contextual_logger/middleware"
require "contextual_logger/formatters/json_formatter"
require "contextual_logger/formatters/color_formatter"
require "otel_log_appender"

SemanticLogger.application = "XIVAuth"
SemanticLogger.environment = ENV["APP_ENV"] || Rails.env.to_s

# default log formatter
Rails.application.middleware.insert_before RailsSemanticLogger::Rack::Logger, ContextualLogger::Middleware

# always try to ship to OTel; if it's not around, this no-ops.
SemanticLogger.add_appender(appender: OtelLogAppender.new)
