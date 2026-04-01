class BlogNotificationsMailer < ApplicationMailer
  def new_post(blog_notification_delivery)
    @blog_notification_delivery = blog_notification_delivery
    @blog_subscription = blog_notification_delivery.blog_subscription
    @campaign = blog_notification_delivery.blog_notification_campaign

    mail(
      to: @blog_subscription.email_address,
      subject: @campaign.post_title,
    )
  end
end
