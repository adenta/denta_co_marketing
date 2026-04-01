require "test_helper"

class BlogNotifications::SendCampaignTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  setup do
    ActionMailer::Base.deliveries.clear
  end

  test "sends to active subscriptions and skips repeat sends" do
    active_subscription = BlogSubscription.create!(
      email_address: "active@example.com",
      status: :active,
      confirmed_at: Time.current,
    )
    BlogSubscription.create!(email_address: "pending@example.com")
    BlogSubscription.create!(
      email_address: "unsubscribed@example.com",
      status: :unsubscribed,
      unsubscribed_at: Time.current,
    )
    campaign = BlogNotificationCampaign.create!(
      external_post_key: "post-1",
      post_title: "New article",
      post_url: "https://example.com/blog/post-1",
      post_summary: "A summary of the new article.",
      trigger_source: "rake_task",
    )

    first_result = nil
    assert_emails 1 do
      first_result = BlogNotifications::SendCampaign.new(
        blog_notification_campaign: campaign,
      ).call
    end

    assert_equal 1, first_result.sent_count
    assert_equal 0, first_result.failed_count
    assert_equal 0, first_result.skipped_count
    assert_equal [ active_subscription.id ], campaign.blog_notification_deliveries.sent.pluck(:blog_subscription_id)

    second_result = nil
    assert_emails 0 do
      second_result = BlogNotifications::SendCampaign.new(
        blog_notification_campaign: campaign,
      ).call
    end

    assert_equal 0, second_result.sent_count
    assert_equal 0, second_result.failed_count
    assert_equal 1, second_result.skipped_count
  end
end
