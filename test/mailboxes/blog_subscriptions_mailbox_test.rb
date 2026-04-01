require "test_helper"

class BlogSubscriptionsMailboxTest < ActionMailbox::TestCase
  include ActionMailer::TestHelper

  setup do
    ActionMailer::Base.deliveries.clear
  end

  test "activates a subscription from inbound email" do
    assert_emails 1 do
      receive_inbound_email_from_mail(
        to: "blog@mail.denta.co",
        from: "Reader <reader@example.com>",
        subject: "Subscribe me",
        body: "Please subscribe me.",
      )
    end

    subscription = BlogSubscription.find_by!(email_address: "reader@example.com")
    assert subscription.active?
    assert_equal "inbound_email", subscription.source

    email = ActionMailer::Base.deliveries.last
    assert_equal [ "reader@example.com" ], email.to
    assert_equal "You are subscribed to Denta blog updates", email.subject
  end

  test "duplicate inbound messages do not resend the welcome email" do
    BlogSubscription.create!(
      email_address: "reader@example.com",
      status: :active,
      source: :inbound_email,
      confirmed_at: Time.current,
    )

    assert_emails 0 do
      receive_inbound_email_from_mail(
        to: "blog@mail.denta.co",
        from: "Reader <reader@example.com>",
        subject: "Still subscribed",
        body: "Checking in.",
      )
    end
  end

  test "ignores obvious automated replies" do
    assert_emails 0 do
      receive_inbound_email_from_mail(
        to: "blog@mail.denta.co",
        from: "Mailer Daemon <mailer-daemon@example.com>",
        subject: "Automatic reply",
        body: "Out of office.",
        headers: {
          "Auto-Submitted" => "auto-replied",
        },
      )
    end

    assert_equal 0, BlogSubscription.count
  end
end
