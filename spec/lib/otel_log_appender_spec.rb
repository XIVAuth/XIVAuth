require "rails_helper"
require "otel_log_appender"

RSpec.describe OtelLogAppender do
  let(:exporter) { OpenTelemetry::SDK::Logs::Export::InMemoryLogRecordExporter.new }
  let(:logger) { SemanticLogger["OtelLogAppenderSpec"] }

  before do
    OpenTelemetry.logger_provider.add_log_record_processor(
      OpenTelemetry::SDK::Logs::Export::SimpleLogRecordProcessor.new(exporter)
    )
  end

  def emitted(message)
    SemanticLogger.flush
    exporter.emitted_log_records.find { |r| r.body == message }
  end

  it "sends the message as the body and everything else as flat attributes" do
    SemanticLogger.named_tagged(request_id: "abc", _mdc: { user: { id: "u1" } }) do
      logger.info("hello", count: 2, nested: { key: "v" })
    end

    record = emitted("hello")
    expect(record.severity_text).to eq("INFO")
    expect(record.attributes).to include(
      "logger.name" => "OtelLogAppenderSpec",
      "request_id" => "abc",
      "user.id" => "u1",
      "count" => 2,
      "nested.key" => "v"
    )
  end

  it "records exceptions with semconv attributes" do
    logger.error("boom", RuntimeError.new("bad"))

    expect(emitted("boom").attributes).to include("exception.type" => "RuntimeError", "exception.message" => "bad")
  end
end
