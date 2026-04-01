class BlogSubscriptionsController < ApplicationController
  allow_unauthenticated_access only: [ :confirm, :unsubscribe ]

  def confirm
    subscription = BlogSubscription.find_for_confirmation(params[:token])

    if subscription.nil?
      redirect_to root_path, alert: "That confirmation link is invalid or has expired."
      return
    end

    subscription.confirm!
    redirect_to root_path, notice: "Your blog subscription is confirmed."
  end

  def unsubscribe
    subscription = BlogSubscription.find_for_unsubscribe(params[:token])

    if subscription.nil?
      redirect_to root_path, alert: "That unsubscribe link is invalid or has expired."
      return
    end

    subscription.unsubscribe!
    redirect_to root_path, notice: "You have been unsubscribed from blog notifications."
  end
end
