# SemanticLogger 6 keeps the named tags as a frozen list and never changes it in place.
# Every write here stores a new frozen list for the same reason.
module LogContext
  TAGS_KEY = :semantic_logger_named_tags

  def self.add(**args)
    tags = Thread.current[TAGS_KEY] || []
    idx, existing = self.find_mdc
    merged = { _mdc: existing.deep_merge(args.deep_symbolize_keys) }

    Thread.current[TAGS_KEY] = (idx.present? ? tags.dup.tap { |list| list[idx] = merged } : tags + [merged]).freeze
  end

  def self.clear
    tags = Thread.current[TAGS_KEY]
    return if tags.nil?

    Thread.current[TAGS_KEY] = tags.reject { |t| t.key?(:_mdc) }.freeze
  end

  def self.get
    _, existing = find_mdc

    return existing
  end

  def self.find_mdc
    tags = Thread.current[TAGS_KEY] || []
    idx = tags.find_index { |t| t[:_mdc].present? }

    [idx, idx.present? ? tags[idx][:_mdc] : { }]
  end
end
