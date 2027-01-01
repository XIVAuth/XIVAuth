require "rails_helper"

RSpec.describe ContextualLogger::Middleware do
  around do |example|
    SemanticLogger.named_tagged(request_id: "abc") { example.run }
  end

  def middleware(&app)
    described_class.new(app)
  end

  it "drops tags pushed during the request" do
    app = middleware { SemanticLogger.push_named_tags(user: "u1") }

    expect { app.call({ }) }.not_to change(SemanticLogger, :named_tags)
  end

  it "drops tags pushed during a request that raises" do
    app = middleware do
      SemanticLogger.push_named_tags(user: "u1")
      raise "boom"
    end

    expect { suppress(RuntimeError) { app.call({ }) } }.not_to change(SemanticLogger, :named_tags)
  end

  it "runs inside the Rails request logger" do
    stack = Rails.application.middleware.map(&:klass)

    expect(stack.index(described_class)).to eq(stack.index(RailsSemanticLogger::Rack::Logger) + 1)
  end
end
