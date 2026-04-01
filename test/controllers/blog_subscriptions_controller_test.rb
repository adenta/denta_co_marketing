require "test_helper"

class BlogSubscriptionsControllerTest < ActionDispatch::IntegrationTest
  test "confirm activates a pending subscription" do
    subscription = BlogSubscription.create!(email_address: "reader@example.com")

    get confirm_blog_subscription_path(token: subscription.confirmation_token)

    assert_redirected_to root_path
    assert subscription.reload.active?
    assert_not_nil subscription.confirmed_at
  end

  test "unsubscribe deactivates an active subscription" do
    subscription = BlogSubscription.create!(
      email_address: "reader@example.com",
      status: :active,
      confirmed_at: Time.current,
    )

    get unsubscribe_blog_subscription_path(token: subscription.unsubscribe_token)

    assert_redirected_to root_path
    assert subscription.reload.unsubscribed?
    assert_not_nil subscription.unsubscribed_at
  end

  test "confirm rejects an invalid token" do
    get confirm_blog_subscription_path(token: "bad-token")

    assert_redirected_to root_path
  end
end
