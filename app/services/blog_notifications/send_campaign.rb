module BlogNotifications
  class SendCampaign
    Result = Struct.new(:sent_count, :failed_count, :skipped_count, keyword_init: true)

    def initialize(blog_notification_campaign:)
      @blog_notification_campaign = blog_notification_campaign
    end

    def call
      sent_count = 0
      failed_count = 0
      skipped_count = 0

      BlogSubscription.active.find_each do |subscription|
        delivery = blog_notification_campaign.blog_notification_deliveries.find_or_initialize_by(
          blog_subscription: subscription,
        )

        if delivery.sent?
          skipped_count += 1
          next
        end

        delivery.update!(
          status: :pending,
          attempted_at: Time.current,
          failure_message: nil,
        )

        begin
          BlogNotificationsMailer.new_post(delivery).deliver_now
          delivery.update!(
            status: :sent,
            attempted_at: Time.current,
            sent_at: Time.current,
            failure_message: nil,
          )
          sent_count += 1
        rescue StandardError => error
          delivery.update!(
            status: :failed,
            attempted_at: Time.current,
            failure_message: error.message.to_s.truncate(255),
          )
          failed_count += 1
        end
      end

      blog_notification_campaign.update!(sent_at: Time.current) if sent_count.positive?

      Result.new(
        sent_count:,
        failed_count:,
        skipped_count:,
      )
    end

    private
      attr_reader :blog_notification_campaign
  end
end
