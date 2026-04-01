require "test_helper"

class BlogNotificationsMailerTest < ActionMailer::TestCase
  include Rails.application.routes.url_helpers

  test "new_post includes the post url and unsubscribe link" do
    subscription = BlogSubscription.create!(
      email_address: "reader@example.com",
      status: :active,
      confirmed_at: Time.current,
    )
    campaign = BlogNotificationCampaign.create!(
      external_post_key: "post-1",
      post_title: "New article",
      post_url: "https://example.com/blog/post-1",
      post_summary: "A summary of the new article.",
      trigger_source: "rake_task",
    )
    delivery = BlogNotificationDelivery.create!(
      blog_notification_campaign: campaign,
      blog_subscription: subscription,
    )

    email = BlogNotificationsMailer.new_post(delivery)

    assert_equal [ "reader@example.com" ], email.to
    assert_equal "New article", email.subject
    assert_includes email.body.encoded, "https://example.com/blog/post-1"
    assert_match(
      %r{http://example.com/blog_subscription/unsubscribe\?token=},
      email.body.encoded,
    )
  end
end
