require "test_helper"

class BlogSubscriptionsMailerTest < ActionMailer::TestCase
  include Rails.application.routes.url_helpers

  test "confirmation includes the confirmation link" do
    subscription = BlogSubscription.create!(email_address: "reader@example.com")

    email = BlogSubscriptionsMailer.confirmation(subscription)

    assert_equal [ "reader@example.com" ], email.to
    assert_equal "Confirm your Denta blog subscription", email.subject
    assert_match(
      %r{http://example.com/blog_subscription/confirm\?token=},
      email.body.encoded,
    )
  end

  test "inbound welcome includes the unsubscribe link" do
    subscription = BlogSubscription.create!(
      email_address: "reader@example.com",
      status: :active,
      source: :inbound_email,
      confirmed_at: Time.current,
    )

    email = BlogSubscriptionsMailer.inbound_welcome(subscription)

    assert_equal [ "reader@example.com" ], email.to
    assert_equal "You are subscribed to Denta blog updates", email.subject
    assert_match(
      %r{http://example.com/blog_subscription/unsubscribe\?token=},
      email.body.encoded,
    )
  end
end
