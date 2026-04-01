require "test_helper"

class Api::V1::BlogSubscriptionsControllerTest < ActionDispatch::IntegrationTest
  include ActionMailer::TestHelper

  setup do
    ActionMailer::Base.deliveries.clear
  end

  test "create stores a pending subscription and sends a confirmation email" do
    verifier = verifier_for(BlogSubscriptions::TurnstileVerifier::Result.new(success: true))

    with_stubbed_singleton_method(BlogSubscriptions::TurnstileVerifier, :new, -> { verifier }) do
      assert_emails 1 do
        post api_v1_blog_subscriptions_path, params: {
          email_address: " Reader@example.com ",
          turnstile_token: "test-turnstile-token",
        }, as: :json
      end
    end

    assert_response :success
    assert_equal(
      "Thanks. If that address can receive messages, we will email next steps shortly.",
      response.parsed_body["message"],
    )

    subscription = BlogSubscription.find_by!(email_address: "reader@example.com")
    assert subscription.pending?
    assert_equal "127.0.0.1", subscription.subscribe_ip_address
    assert_not_nil subscription.confirmation_sent_at
  end

  test "create does not resend confirmation for an already active subscription" do
    BlogSubscription.create!(
      email_address: "reader@example.com",
      status: :active,
      source: :inbound_email,
      confirmed_at: Time.current,
    )
    verifier = verifier_for(BlogSubscriptions::TurnstileVerifier::Result.new(success: true))

    with_stubbed_singleton_method(BlogSubscriptions::TurnstileVerifier, :new, -> { verifier }) do
      assert_emails 0 do
        post api_v1_blog_subscriptions_path, params: {
          email_address: "reader@example.com",
          turnstile_token: "test-turnstile-token",
        }, as: :json
      end
    end

    assert_response :success
    assert_equal 1, BlogSubscription.count
    assert BlogSubscription.find_by!(email_address: "reader@example.com").active?
  end

  test "create rejects an invalid verification challenge" do
    verifier = verifier_for(
      BlogSubscriptions::TurnstileVerifier::Result.new(
        success: false,
        message: "Please retry the verification challenge.",
        error_code: :invalid_token,
      ),
    )

    with_stubbed_singleton_method(BlogSubscriptions::TurnstileVerifier, :new, -> { verifier }) do
      assert_emails 0 do
        post api_v1_blog_subscriptions_path, params: {
          email_address: "reader@example.com",
          turnstile_token: "bad-token",
        }, as: :json
      end
    end

    assert_response :unprocessable_entity
    assert_equal [ "Please retry the verification challenge." ], response.parsed_body.dig("errors", "base")
    assert_equal 0, BlogSubscription.count
  end

  test "create returns service unavailable when turnstile is not configured" do
    verifier = verifier_for(
      BlogSubscriptions::TurnstileVerifier::Result.new(
        success: false,
        message: "Subscriptions are temporarily unavailable.",
        error_code: :configuration,
      ),
    )

    with_stubbed_singleton_method(BlogSubscriptions::TurnstileVerifier, :new, -> { verifier }) do
      post api_v1_blog_subscriptions_path, params: {
        email_address: "reader@example.com",
        turnstile_token: "token",
      }, as: :json
    end

    assert_response :service_unavailable
    assert_equal "Subscriptions are temporarily unavailable.", response.parsed_body["message"]
  end

  private
    def verifier_for(result)
      Object.new.tap do |verifier|
        verifier.define_singleton_method(:verify) { |**_kwargs| result }
      end
    end
end
