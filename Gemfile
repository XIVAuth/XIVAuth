source "https://rubygems.org"
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

ruby ">= 4.0.0", "< 4.1"

# Rails.
gem "rails", "~> 8.1.0"

# Core systems
gem "msgpack", "~> 1.8"
gem "pg", "~> 1.7"
gem "puma", "~> 8.2"
gem "redis", "~> 6.1"

# Platform-specific
gem "tzinfo-data", platforms: %i[windows jruby]

# Frontend/Pipeline things
gem "cssbundling-rails"
gem "jsbundling-rails"
gem "propshaft"
gem "stimulus-rails"
gem "turbo-rails"

gem "gon", "~> 8.0"

# Asset management
gem "aws-sdk-s3", "~> 1.248", require: false
gem "image_processing", "~> 2.3"
gem "ruby-vips", "~> 2.0"
gem "shrine", "~> 3.12"

# JSON API
gem "jbuilder"

# Performance
gem "bootsnap", require: false

# Mail Services
gem "email_address", "~> 0.2"
gem "postmark-rails", "~> 0.22.1"
gem "premailer-rails", "~> 1.12"
gem "cloudflare-email_service", "~> 0.3.0"

# Internal Security
gem "rack-cors", "~> 3.0.0"

# Workers
gem "sidekiq", "~> 8.1"
gem "sidekiq-cron", "~> 2.3"
gem "sidekiq-throttled", "~> 2.0"

# Authentication / Authorization
gem "cancancan", "~> 3.5"
gem "devise", "~> 5.0"
gem "devise-pwned_password", "~> 0.2.0"
gem "zxcvbn", "~> 1.0"

# Authn (MFA)
gem "devise-two-factor", "~> 6.1"
gem "rqrcode", "~> 3.2"
gem "webauthn", "~> 3.5.2"

# OAuth2 Providers
gem "omniauth-github", "~> 2.0"
gem "omniauth-oauth2", "~> 1.8"
gem "omniauth-twitch", "~> 1.2"
gem "omniauth_openid_connect", "~> 0.8"

# Outbound OAuth2
gem "doorkeeper", "~> 5.9.10"
gem "doorkeeper-device_authorization_grant",
    github: "XIVAuth/doorkeeper-device_authorization_grant",
    ref: "f84062469900890461b1f03d9c37960236413321"

# Feature flags
gem "flipper", "~> 1.5"
gem "flipper-active_record", "~> 1.3"
gem "flipper-ui", "~> 1.3"

# Internal security
gem "jwt", "~> 3.4"
gem "jwt-eddsa", "~> 2.0"
gem "omniauth-rails_csrf_protection", "~> 2.0"
gem "rails_cloudflare_turnstile", "~> 0.4"

# CA certificates
gem "certificate_authority", "~> 1.1"

# HTTP Requests
gem "faraday", "~> 2.16"

# Better logging
gem "rails_semantic_logger", "~> 5.4"

# Observability (Sentry) - temp for now
gem "sentry-rails", "~> 7.0"
gem "sentry-ruby", "~> 7.0"
gem "sentry-sidekiq", "~> 7.0"
gem "sentry-opentelemetry", "~> 7.0"

# Tracing (exported to Sentry via OTLP)
gem "opentelemetry-exporter-otlp", "~> 0.37"
gem "opentelemetry-exporter-otlp-logs", "~> 0.7"
gem "opentelemetry-instrumentation-all", "~> 0.103"
gem "opentelemetry-logs-sdk", "~> 0.4"
gem "opentelemetry-sdk", "~> 1.14"
gem "stackprof", "~> 0.2"

# Heroku dependencies
gem "rexml", "~> 3.4.8"

# Helpers
gem "browser", "~> 6.0"
gem "meta-tags", "~> 2.25"
gem "pagy", "~> 43.8"
gem "search_cop", "~> 1.4"
gem "store_model", "~> 4.7"

group :production do
  # Handle Cloudflare IPs in our X-Forwarded-For chain
  gem "cloudflare-rails", "~> 8.1"
end

group :development, :test do
  gem "debug", platforms: %i[mri windows]

  gem "amazing_print"

  gem "factory_bot_rails", "~> 6.5"
  gem "faker", "~> 3.4"
  gem "rspec_junit_formatter", "~> 0.6", require: false
  gem "rspec-rails", "~> 8.0"
  gem "simplecov", require: false
  gem "simplecov-cobertura", require: false
  gem "test-prof", "~> 1.7"

  # Analysis tools
  gem "brakeman", require: false

  gem "rubocop", require: false
  gem "rubocop-factory_bot", require: false
  gem "rubocop-rails", require: false
  gem "rubocop-rspec", require: false
  gem "rubocop-rspec_rails", require: false
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"

  # Add speed badges [https://github.com/MiniProfiler/rack-mini-profiler]
  gem "rack-mini-profiler"

  # Speed up commands on slow machines / big apps [https://github.com/rails/spring]
  # gem "spring"
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  gem "capybara"
  gem "selenium-webdriver"
end
