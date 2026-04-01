class ApplicationMailbox < ActionMailbox::Base
  routing /^blog@mail\.denta\.co$/i => :blog_subscriptions
  routing :all => :inbound_forwarding
end
