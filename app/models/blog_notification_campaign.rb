class BlogNotificationCampaign < ApplicationRecord
  has_many :blog_notification_deliveries, dependent: :destroy
  has_many :blog_subscriptions, through: :blog_notification_deliveries

  validates :external_post_key, presence: true, uniqueness: true
  validates :post_title, presence: true
  validates :post_url, presence: true
  validates :post_summary, presence: true
  validates :trigger_source, presence: true
end
