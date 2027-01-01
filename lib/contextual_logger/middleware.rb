require "contextual_logger"

class ContextualLogger::Middleware
  def initialize(app)
    @app = app
  end

  def call(env)
    SemanticLogger::Context.named_tagged({ }) { @app.call(env) }
  end
end
