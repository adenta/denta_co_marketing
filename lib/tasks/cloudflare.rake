namespace :cloudflare do
  namespace :turnstile do
    namespace :blog_subscriptions do
      desc "Create or update the blog subscription Turnstile widget"
      task apply: :environment do
        host = Rails.application.routes.default_url_options[:host].to_s.split(":").first
        domains = ENV.fetch("CLOUDFLARE_TURNSTILE_HOSTNAMES", host).split(",")
        widget = Cloudflare::TurnstileWidget.new(
          account_id: ENV["CLOUDFLARE_ACCOUNT_ID"],
          api_token: ENV["CLOUDFLARE_API_TOKEN"],
          name: "Denta blog subscriptions",
          domains:,
          sitekey: ENV["CLOUDFLARE_TURNSTILE_SITEKEY"],
        )

        result = widget.apply!

        puts "Applied Turnstile widget."
        puts "Site key: #{result["sitekey"] || ENV["CLOUDFLARE_TURNSTILE_SITEKEY"] || "(not returned)"}"
        puts "Secret: #{result["secret"] ? "[REDACTED]" : "Store the returned secret from Cloudflare in CLOUDFLARE_TURNSTILE_SECRET_KEY."}"
      end
    end
  end

  namespace :waf do
    namespace :blog_subscriptions do
      desc "Create or update the blog subscription rate limit rule"
      task apply: :environment do
        rule = Cloudflare::RateLimitRule.new(
          zone_id: ENV["CLOUDFLARE_ZONE_ID"],
          api_token: ENV["CLOUDFLARE_API_TOKEN"],
          name: "Denta blog subscriptions",
          path: "/api/v1/blog_subscriptions",
        )

        result = rule.apply!

        puts "Applied Cloudflare rate limit rule."
        puts "Ruleset id: #{result["id"] || "(not returned)"}"
      end
    end
  end
end
