require "rails_helper"

RSpec.describe "Admin::SiteAnnouncements", type: :request do
  let(:admin) { FactoryBot.create(:user, roles: ["admin"]) }
  let(:valid_params) do
    { site_announcement: { title: "JWT change", body: "Keys are <b>changing</b>.", severity: "warning",
                           audience: "developers", start_date: 1.hour.ago.iso8601, published: "1" } }
  end

  context "as an admin" do
    before { sign_in admin }

    it "lists announcements" do
      FactoryBot.create(:site_announcement, title: "Listed one")
      get admin_site_announcements_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Listed one")
    end

    it "creates an announcement" do
      expect { post admin_site_announcements_path, params: valid_params }
        .to change(SiteAnnouncement, :count).by(1)
      expect(response).to redirect_to(admin_site_announcements_path)
    end

    it "re-renders the form on invalid input" do
      post admin_site_announcements_path, params: { site_announcement: { title: "", body: "" } }
      expect(response).to have_http_status(:unprocessable_content)
    end

    it "updates an announcement" do
      announcement = FactoryBot.create(:site_announcement)
      patch admin_site_announcement_path(announcement), params: { site_announcement: { title: "New title" } }
      expect(announcement.reload.title).to eq("New title")
    end

    it "deletes an announcement" do
      announcement = FactoryBot.create(:site_announcement)
      expect { delete admin_site_announcement_path(announcement) }.to change(SiteAnnouncement, :count).by(-1)
    end
  end

  context "as a regular user" do
    it "does not allow access" do
      sign_in FactoryBot.create(:user)
      expect { get admin_site_announcements_path }.to raise_error(ActionController::RoutingError)
    end
  end
end

RSpec.describe "Site announcement banners", type: :request do
  let(:user) { FactoryBot.create(:user) }

  before { sign_in user }

  it "shows an active announcement for its audience" do
    FactoryBot.create(:site_announcement, title: "Hello banner")
    get root_path
    expect(response.body).to include("Hello banner")
  end

  it "hides drafts, expired and other-audience announcements" do
    FactoryBot.create(:site_announcement, title: "Draft one", published: false)
    FactoryBot.create(:site_announcement, title: "Expired one", start_date: 2.days.ago, end_date: 1.day.ago)
    FactoryBot.create(:site_announcement, title: "Developer only", audience: "developers")
    get root_path
    expect(response.body).not_to include("Draft one", "Expired one", "Developer only")
  end

  it "removes scripts from the body and hardens links" do
    FactoryBot.create(:site_announcement,
           body: '<script>alert(1)</script><a href="https://example.test" onclick="x()">link</a>')
    get root_path
    expect(response.body).not_to include("<script>alert(1)")
    expect(response.body).not_to include("onclick")
    expect(response.body).to include('rel="noopener noreferrer"')
  end

  it "omits the close button for non-dismissible announcements" do
    FactoryBot.create(:site_announcement, dismissible: false)
    get root_path
    expect(response.body).not_to include("announcements--dismiss#dismiss")
  end
end

RSpec.describe "Site announcement banner on the marketing hero", type: :request do
  it "renders the banner once, inside the hero" do
    FactoryBot.create(:site_announcement, title: "Hero banner")
    get root_path
    hero = response.body[/<section id="hero".*?<\/section>/m]
    expect(hero).to include("Hero banner")
    expect(response.body.scan("Hero banner").size).to eq(1)
  end
end
