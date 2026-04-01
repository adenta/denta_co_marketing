class BlogSubscriptionsMailbox < ApplicationMailbox
  def process
    return if automated_message?

    BlogSubscriptions::ActivateFromInboundEmail.new(
      email_address: sender_address,
    ).call
  end

  private
    def automated_message?
      sender_address.blank? ||
        auto_submitted_header? ||
        precedence_header? ||
        autoresponder_header? ||
        automated_sender_address? ||
        automated_subject?
    end

    def sender_address
      @sender_address ||= inbound_email.mail.from&.first.to_s.strip.downcase
    end

    def auto_submitted_header?
      value = header_value("Auto-Submitted")
      value.present? && value.casecmp("no") != 0
    end

    def precedence_header?
      value = header_value("Precedence")
      value.present? && value.match?(/\A(?:bulk|junk|list)\z/i)
    end

    def autoresponder_header?
      header_value("X-Autoreply").present? || header_value("X-Autorespond").present?
    end

    def automated_sender_address?
      sender_address.match?(/\A(?:mailer-daemon|postmaster|no-?reply|do-?not-?reply)@/i)
    end

    def automated_subject?
      inbound_email.mail.subject.to_s.match?(/\b(?:automatic reply|auto(?:matic)? response|out of office|vacation)\b/i)
    end

    def header_value(name)
      inbound_email.mail[name].to_s.strip
    end
end
