require "test_helper"

class BlogSubscriptionTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    subscription = BlogSubscription.create!(email_address: " Reader@Example.com ")

    assert_equal "reader@example.com", subscription.email_address
  end

  test "confirmation and unsubscribe tokens resolve the record" do
    subscription = BlogSubscription.create!(email_address: "reader@example.com")

    assert_equal subscription, BlogSubscription.find_for_confirmation(subscription.confirmation_token)
    assert_equal subscription, BlogSubscription.find_for_unsubscribe(subscription.unsubscribe_token)
  end

  test "confirm and unsubscribe transition the subscription state" do
    subscription = BlogSubscription.create!(email_address: "reader@example.com")

    subscription.confirm!
    assert subscription.active?
    assert_not_nil subscription.confirmed_at

    subscription.unsubscribe!
    assert subscription.unsubscribed?
    assert_not_nil subscription.unsubscribed_at
  end
end
