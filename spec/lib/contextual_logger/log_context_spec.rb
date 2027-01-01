require "rails_helper"
require "contextual_logger/log_context"

RSpec.describe LogContext do
  before { LogContext.clear }
  after { LogContext.clear }

  it "adds and merges context" do
    LogContext.add(a: 1)
    LogContext.add(b: 2)

    expect(LogContext.get).to eq({ a: 1, b: 2 })
  end

  it "works while a request tag is pushed" do
    SemanticLogger.push_named_tags({ request_id: "abc" })

    expect { LogContext.add(a: 1) }.not_to raise_error
    expect(SemanticLogger.named_tags).to include(request_id: "abc")

    LogContext.clear
    expect(LogContext.get).to eq({})
    expect(SemanticLogger.named_tags).to eq({ request_id: "abc" })
    SemanticLogger.pop_named_tags(1)
  end
end
