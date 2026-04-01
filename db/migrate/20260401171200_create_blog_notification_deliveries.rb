class CreateBlogNotificationDeliveries < ActiveRecord::Migration[8.1]
  def change
    create_table :blog_notification_deliveries, id: :uuid do |t|
      t.references :blog_notification_campaign, null: false, foreign_key: true, type: :uuid
      t.references :blog_subscription, null: false, foreign_key: true, type: :uuid
      t.integer :status, null: false, default: 0
      t.datetime :attempted_at
      t.datetime :sent_at
      t.string :failure_message
      t.timestamps
    end

    add_index(
      :blog_notification_deliveries,
      [ :blog_notification_campaign_id, :blog_subscription_id ],
      unique: true,
      name: "index_blog_notification_deliveries_on_campaign_and_subscription",
    )
    add_index :blog_notification_deliveries, :status
  end
end
