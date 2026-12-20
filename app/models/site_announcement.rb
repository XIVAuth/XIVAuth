class SiteAnnouncement < ApplicationRecord
  SEVERITIES = %w[info success warning danger].freeze
  AUDIENCES = %w[all signed_in developers admins].freeze
  CACHE_KEY = "site_announcements/active".freeze
  CACHE_TTL = 1.minute

  validates :title, :body, :start_date, presence: true
  validates :severity, inclusion: { in: SEVERITIES }
  validates :audience, inclusion: { in: AUDIENCES }
  validate :end_date_after_start_date

  after_commit -> { Rails.cache.delete(CACHE_KEY) }

  scope :published, -> { where(published: true) }
  scope :active, lambda {
    now = Time.current
    where(start_date: ..now).merge(where(end_date: nil).or(where(end_date: (now + 1.second)..)))
  }
  scope :visible_to, ->(user) { where(audience: audiences_for(user)) }

  # Audiences that a viewer belongs to. A nil user is a visitor who is not signed in.
  def self.audiences_for(user)
    return %w[all] if user.nil?

    audiences = %w[all signed_in]
    audiences << "developers" if user.developer?
    audiences << "admins" if user.admin?
    audiences
  end

  # Published, active announcements for all audiences. Cached for a short time to avoid a query on every page.
  def self.cached_current
    Rails.cache.fetch(CACHE_KEY, expires_in: CACHE_TTL) do
      published.active.order(:start_date).to_a
    end
  end

  private def end_date_after_start_date
    return if end_date.blank? || start_date.blank?

    errors.add(:end_date, "must be after the start date") if end_date <= start_date
  end
end
