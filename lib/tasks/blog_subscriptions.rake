namespace :blog do
  namespace :subscriptions do
    desc "Send a blog notification email campaign to active subscribers"
    task :notify, [ :external_post_key, :post_title, :post_url, :post_summary ] => :environment do |_task, args|
      external_post_key = args[:external_post_key].to_s.strip
      post_title = args[:post_title].to_s.strip
      post_url = args[:post_url].to_s.strip
      post_summary = args[:post_summary].to_s.strip

      if [ external_post_key, post_title, post_url, post_summary ].any?(&:blank?)
        raise ArgumentError, "Usage: rake blog:subscriptions:notify[external_post_key,post_title,post_url,post_summary]"
      end

      campaign = BlogNotificationCampaign.find_or_initialize_by(external_post_key:)
      campaign.assign_attributes(
        post_title:,
        post_url:,
        post_summary:,
        trigger_source: "rake_task",
      )
      campaign.save!

      result = BlogNotifications::SendCampaign.new(
        blog_notification_campaign: campaign,
      ).call

      puts "Campaign #{campaign.external_post_key} processed."
      puts "Sent: #{result.sent_count}"
      puts "Failed: #{result.failed_count}"
      puts "Skipped: #{result.skipped_count}"
    end
  end
end
