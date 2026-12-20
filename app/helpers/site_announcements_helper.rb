module SiteAnnouncementsHelper
  ALLOWED_TAGS = %w[a strong em code br ul ol li p].freeze
  ALLOWED_ATTRIBUTES = %w[href title].freeze

  SEVERITY_STYLES = {
    "info" => { alert_class: "alert-info", icon: "bi-info-circle-fill" },
    "success" => { alert_class: "alert-success", icon: "bi-check-circle-fill" },
    "warning" => { alert_class: "alert-warning", icon: "bi-exclamation-triangle-fill" },
    "danger" => { alert_class: "alert-danger", icon: "bi-exclamation-octagon-fill" }
  }.freeze

  # Announcements that the current viewer can see.
  def current_announcements
    audiences = SiteAnnouncement.audiences_for(current_user)
    @current_announcements ||= SiteAnnouncement.cached_current.select { |a| audiences.include?(a.audience) }
  end

  def announcement_style(announcement)
    SEVERITY_STYLES.fetch(announcement.severity, SEVERITY_STYLES["info"])
  end

  # Strips all markup outside the allowlist. Links open safely.
  def announcement_body(announcement)
    clean = sanitize(announcement.body, tags: ALLOWED_TAGS, attributes: ALLOWED_ATTRIBUTES)
    fragment = Nokogiri::HTML5.fragment(clean)
    fragment.css("a").each { |link| link["rel"] = "noopener noreferrer" }
    fragment.to_html.html_safe # rubocop:disable Rails/OutputSafety -- output of sanitize, links only edited
  end
end
