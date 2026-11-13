require "semantic_logger"
require "semantic_logger/appender/open_telemetry"

class OtelLogAppender < SemanticLogger::Appender::OpenTelemetry
  PRIMITIVES = [String, Integer, Float, TrueClass, FalseClass].freeze

  SEVERITY = {
    trace: OpenTelemetry::Logs::SeverityNumber::SEVERITY_NUMBER_TRACE,
    debug: OpenTelemetry::Logs::SeverityNumber::SEVERITY_NUMBER_DEBUG,
    info: OpenTelemetry::Logs::SeverityNumber::SEVERITY_NUMBER_INFO,
    warn: OpenTelemetry::Logs::SeverityNumber::SEVERITY_NUMBER_WARN,
    error: OpenTelemetry::Logs::SeverityNumber::SEVERITY_NUMBER_ERROR,
    fatal: OpenTelemetry::Logs::SeverityNumber::SEVERITY_NUMBER_FATAL
  }.freeze

  def log(log)
    @logger.on_emit(
      severity_text: log.level.to_s.upcase,
      severity_number: SEVERITY.fetch(log.level, OpenTelemetry::Logs::SeverityNumber::SEVERITY_NUMBER_UNSPECIFIED),
      timestamp: log.time,
      body: SemanticLogger::Utils.encode_utf8(log.message || log.exception&.message || ""),
      attributes: SemanticLogger::Utils.encode_utf8(attributes_for(log)),
      context: (log.context && log.context[:open_telemetry]) || OpenTelemetry::Context.current
    )
    true
  end

  private def attributes_for(log)
    attributes = {
      "logger.name" => log.name,
      "thread.name" => log.thread_name,
      "duration_ms" => log.duration,
      "metric" => log.metric
    }

    attributes["tags"] = log.tags if log.tags.present?

    if log.exception
      attributes["exception.type"] = log.exception.class.name
      attributes["exception.message"] = log.exception.message
      attributes["exception.stacktrace"] = log.exception.backtrace&.join("\n")
    end

    # LogContext keeps its data under a private _mdc key; surface it at the top level like any other named tag.
    named_tags = log.named_tags.dup
    named_tags.merge!(named_tags.delete(:_mdc) || { })
    flatten(named_tags, attributes)

    flatten(log.payload, attributes) if log.payload.is_a?(Hash)
    attributes["payload"] = coerce(log.payload) if log.payload? && !log.payload.is_a?(Hash)

    attributes.compact
  end

  private def flatten(hash, out, prefix = nil)
    hash.each do |key, value|
      name = prefix ? "#{prefix}.#{key}" : key.to_s

      case value
      when Hash then flatten(value, out, name)
      when Array then out[name] = value.map { |e| coerce(e) }
      else out[name] = coerce(value)
      end
    end

    out
  end

  private def coerce(value)
    case value
    when nil, *PRIMITIVES then value
    when Hash, Array then value.to_json
    else value.to_s
    end
  end
end
