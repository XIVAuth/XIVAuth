require "rails_helper"

RSpec.describe SiteAnnouncement, type: :model do
  describe "validations" do
    it "accepts a valid announcement" do
      expect(FactoryBot.build(:site_announcement)).to be_valid
    end

    it "rejects an unknown severity" do
      expect(FactoryBot.build(:site_announcement, severity: "loud")).not_to be_valid
    end

    it "rejects an unknown audience" do
      expect(FactoryBot.build(:site_announcement, audience: "nobody")).not_to be_valid
    end

    it "rejects an end date before the start date" do
      announcement = FactoryBot.build(:site_announcement, start_date: 1.hour.ago, end_date: 2.hours.ago)
      expect(announcement).not_to be_valid
      expect(announcement.errors[:end_date]).to be_present
    end
  end

  describe ".active" do
    it "includes announcements that started and have no end date" do
      announcement = FactoryBot.create(:site_announcement, start_date: 1.minute.ago, end_date: nil)
      expect(described_class.active).to include(announcement)
    end

    it "includes announcements that end in the future" do
      announcement = FactoryBot.create(:site_announcement, start_date: 1.hour.ago, end_date: 1.hour.from_now)
      expect(described_class.active).to include(announcement)
    end

    it "excludes announcements that start in the future" do
      announcement = FactoryBot.create(:site_announcement, start_date: 1.hour.from_now)
      expect(described_class.active).not_to include(announcement)
    end

    it "excludes announcements that already ended" do
      announcement = FactoryBot.create(:site_announcement, start_date: 2.hours.ago, end_date: 1.hour.ago)
      expect(described_class.active).not_to include(announcement)
    end
  end

  describe ".published" do
    it "excludes drafts" do
      draft = FactoryBot.create(:site_announcement, published: false)
      expect(described_class.published).not_to include(draft)
    end
  end

  describe ".audiences_for / .visible_to" do
    let(:plain_user) { FactoryBot.create(:user) }
    let(:developer) { FactoryBot.create(:user, :developer) }
    let(:admin) { FactoryBot.create(:user, roles: ["admin"]) }

    it "gives visitors only the public audience" do
      expect(described_class.audiences_for(nil)).to eq(%w[all])
    end

    it "gives signed-in users the signed_in audience" do
      expect(described_class.audiences_for(plain_user)).to eq(%w[all signed_in])
    end

    it "adds developers and admins by role" do
      expect(described_class.audiences_for(developer)).to include("developers")
      expect(described_class.audiences_for(admin)).to include("admins")
    end

    it "filters announcements by audience" do
      public_one = FactoryBot.create(:site_announcement, audience: "all")
      dev_one = FactoryBot.create(:site_announcement, audience: "developers")

      expect(described_class.visible_to(plain_user)).to contain_exactly(public_one)
      expect(described_class.visible_to(developer)).to contain_exactly(public_one, dev_one)
    end
  end
end
