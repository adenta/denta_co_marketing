class BlogNotificationDelivery < ApplicationRecord
  belongs_to :blog_notification_campaign
  belongs_to :blog_subscription

  enum :status, {
    pending: 0,
    sent: 1,
    failed: 2
  }, default: :pending

  validates :status, presence: true
  validates(
    :blog_subscription_id,
    uniqueness: { scope: :blog_notification_campaign_id },
  )

  delegate :email_address, to: :blog_subscription
  delegate :post_title, :post_summary, :post_url, to: :blog_notification_campaign
end
