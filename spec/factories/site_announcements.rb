FactoryBot.define do
  factory :site_announcement do
    title { "Scheduled maintenance" }
    body { "Maintenance is <strong>planned</strong> this weekend." }
    severity { "info" }
    audience { "all" }
    start_date { 1.hour.ago }
    end_date { nil }
    dismissible { true }
    published { true }
  end
end
