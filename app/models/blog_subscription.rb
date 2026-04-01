class BlogSubscription < ApplicationRecord
  CONFIRM_PURPOSE = :blog_subscription_confirmation
  UNSUBSCRIBE_PURPOSE = :blog_subscription_unsubscribe
  CONFIRM_EXPIRATION = 14.days
  UNSUBSCRIBE_EXPIRATION = 1.year

  has_many :blog_notification_deliveries, dependent: :destroy
  has_many :blog_notification_campaigns, through: :blog_notification_deliveries

  enum :status, {
    pending: 0,
    active: 1,
    unsubscribed: 2
  }, default: :pending

  enum :source, {
    web_form: 0,
    inbound_email: 1
  }, default: :web_form

  normalizes :email_address, with: ->(value) { value.to_s.strip.downcase }

  validates :email_address, presence: true, uniqueness: true
  validates :status, presence: true
  validates :source, presence: true

  def self.find_for_confirmation(token)
    find_signed(token, purpose: CONFIRM_PURPOSE)
  end

  def self.find_for_unsubscribe(token)
    find_signed(token, purpose: UNSUBSCRIBE_PURPOSE)
  end

  def confirmation_token(expires_in: CONFIRM_EXPIRATION)
    signed_id(purpose: CONFIRM_PURPOSE, expires_in:)
  end

  def unsubscribe_token(expires_in: UNSUBSCRIBE_EXPIRATION)
    signed_id(purpose: UNSUBSCRIBE_PURPOSE, expires_in:)
  end

  def confirm!
    return if active?

    update!(
      status: :active,
      confirmed_at: Time.current,
      unsubscribed_at: nil,
    )
  end

  def unsubscribe!
    return if unsubscribed?

    update!(
      status: :unsubscribed,
      unsubscribed_at: Time.current,
    )
  end
end
