class CreateBlogNotificationCampaigns < ActiveRecord::Migration[8.1]
  def change
    create_table :blog_notification_campaigns, id: :uuid do |t|
      t.string :external_post_key, null: false
      t.string :post_title, null: false
      t.string :post_url, null: false
      t.text :post_summary, null: false
      t.datetime :sent_at
      t.string :trigger_source, null: false, default: "rake_task"
      t.timestamps
    end

    add_index :blog_notification_campaigns, :external_post_key, unique: true
  end
end
