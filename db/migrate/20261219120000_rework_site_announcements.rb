class ReworkSiteAnnouncements < ActiveRecord::Migration[8.1]
  def up
    # "type" makes ActiveRecord expect single-table inheritance.
    rename_column :site_announcements, :type, :severity

    execute "UPDATE site_announcements SET severity = 'info' WHERE severity IS NULL"
    execute "UPDATE site_announcements SET title = '' WHERE title IS NULL"
    execute "UPDATE site_announcements SET body = '' WHERE body IS NULL"
    execute "UPDATE site_announcements SET start_date = created_at WHERE start_date IS NULL"

    change_column_default :site_announcements, :severity, "info"
    change_column_null :site_announcements, :severity, false
    change_column_null :site_announcements, :title, false
    change_column_null :site_announcements, :body, false
    change_column_default :site_announcements, :start_date, -> { "CURRENT_TIMESTAMP" }
    change_column_null :site_announcements, :start_date, false

    add_column :site_announcements, :audience, :string, null: false, default: "all"
    add_column :site_announcements, :dismissible, :boolean, null: false, default: true
    add_column :site_announcements, :published, :boolean, null: false, default: false
  end

  def down
    remove_column :site_announcements, :published
    remove_column :site_announcements, :dismissible
    remove_column :site_announcements, :audience

    change_column_null :site_announcements, :start_date, true
    change_column_default :site_announcements, :start_date, nil
    change_column_null :site_announcements, :body, true
    change_column_null :site_announcements, :title, true
    change_column_null :site_announcements, :severity, true
    change_column_default :site_announcements, :severity, nil

    rename_column :site_announcements, :severity, :type
  end
end
