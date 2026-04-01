require "test_helper"
require "rake"

class BlogSubscriptionsTaskTest < ActiveSupport::TestCase
  include ActionMailer::TestHelper

  setup do
    DentaCoMarketing::Application.load_tasks unless Rake::Task.task_defined?("blog:subscriptions:notify")
    Rake::Task["blog:subscriptions:notify"].reenable
    ActionMailer::Base.deliveries.clear
  end

  test "notify creates a campaign and sends to active subscribers" do
    BlogSubscription.create!(
      email_address: "reader@example.com",
      status: :active,
      confirmed_at: Time.current,
    )

    assert_emails 1 do
      Rake::Task["blog:subscriptions:notify"].invoke(
        "post-1",
        "New article",
        "https://example.com/blog/post-1",
        "A summary of the article.",
      )
    end

    campaign = BlogNotificationCampaign.find_by!(external_post_key: "post-1")
    assert_equal "New article", campaign.post_title
    assert_equal 1, campaign.blog_notification_deliveries.sent.count
  end
end
