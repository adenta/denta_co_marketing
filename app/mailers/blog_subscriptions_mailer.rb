class BlogSubscriptionsMailer < ApplicationMailer
  def confirmation(blog_subscription)
    @blog_subscription = blog_subscription

    mail(
      to: blog_subscription.email_address,
      subject: "Confirm your Denta blog subscription",
    )
  end

  def inbound_welcome(blog_subscription)
    @blog_subscription = blog_subscription

    mail(
      to: blog_subscription.email_address,
      subject: "You are subscribed to Denta blog updates",
    )
  end
end
