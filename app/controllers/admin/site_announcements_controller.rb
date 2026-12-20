class Admin::SiteAnnouncementsController < Admin::AdminController
  include Pagy::Method

  layout "chroma/page"

  before_action :set_announcement, only: %i[edit update destroy]

  def index
    @pagy, @announcements = pagy(SiteAnnouncement.order(start_date: :desc))
  end

  def new
    @announcement = SiteAnnouncement.new(start_date: Time.current)
  end

  def edit; end

  def create
    @announcement = SiteAnnouncement.new(announcement_params)

    if @announcement.save
      redirect_to admin_site_announcements_path, notice: "Announcement created."
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @announcement.update(announcement_params)
      redirect_to admin_site_announcements_path, notice: "Announcement updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @announcement.destroy!
    redirect_to admin_site_announcements_path, notice: "Announcement deleted."
  end

  private def set_announcement
    @announcement = SiteAnnouncement.find(params.expect(:id))
  end

  private def announcement_params
    params.expect(site_announcement: %i[title body severity audience start_date end_date dismissible published])
  end
end
