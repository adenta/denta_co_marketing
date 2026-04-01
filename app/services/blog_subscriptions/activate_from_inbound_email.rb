module BlogSubscriptions
  class ActivateFromInboundEmail
    def initialize(email_address:)
      @email_address = email_address
    end

    def call
      subscription = BlogSubscription.find_or_initialize_by(email_address:)
      return subscription if subscription.persisted? && subscription.active?

      subscription.assign_attributes(
        source: :inbound_email,
        status: :active,
        confirmed_at: Time.current,
        unsubscribed_at: nil,
      )
      subscription.save!

      BlogSubscriptionsMailer.inbound_welcome(subscription).deliver_now
      subscription
    end

    private
      attr_reader :email_address
  end
end
