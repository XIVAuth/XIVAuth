require "contextual_logger/middleware"

SemanticLogger.application = "XIVAuth"
SemanticLogger.environment = ENV["APP_ENV"] || Rails.env.to_s

Rails.application.middleware.insert_after RailsSemanticLogger::Rack::Logger, ContextualLogger::Middleware
