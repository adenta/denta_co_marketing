# Be sure to restart your server when you modify this file.

# Define an application-wide content security policy.
# See the Securing Rails Applications Guide for more information:
# https://guides.rubyonrails.org/security.html#content-security-policy-header

vite_origin = ViteRuby.config.origin
vite_websocket_origin = "#{ViteRuby.config.protocol == "https" ? "wss" : "ws"}://#{ViteRuby.config.host_with_port}"
vite_localhost_origin = "#{ViteRuby.config.protocol}://localhost:#{ViteRuby.config.port}"
vite_localhost_websocket_origin = "#{ViteRuby.config.protocol == "https" ? "wss" : "ws"}://localhost:#{ViteRuby.config.port}"

Rails.application.configure do
  config.content_security_policy do |policy|
    turnstile_origin = "https://challenges.cloudflare.com"
    youtube_origin = "https://www.youtube.com"

    policy.default_src :self
    policy.base_uri :self
    policy.connect_src :self
    policy.font_src :self, :data
    policy.form_action :self
    policy.frame_ancestors :none
    policy.frame_src :self, youtube_origin, "https://www.youtube-nocookie.com", turnstile_origin
    policy.img_src :self, :https, :data
    policy.media_src :self, "https://f005.backblazeb2.com"
    policy.object_src :none
    policy.report_uri "/csp-violation-reports" unless Rails.env.development?
    policy.script_src :self, turnstile_origin, youtube_origin
    policy.style_src :self, :unsafe_inline
    policy.style_src_attr :unsafe_inline

    if Rails.env.development?
      policy.connect_src *policy.connect_src, vite_origin, vite_websocket_origin, vite_localhost_origin, vite_localhost_websocket_origin
      policy.script_src *policy.script_src, :unsafe_eval, vite_origin, vite_localhost_origin
    end

    policy.script_src *policy.script_src, :blob if Rails.env.test?
  end

  # Cookie-store sessions may not have an id for anonymous requests, so fall back
  # to a generated per-request nonce to keep Vite's inline React refresh preamble working.
  config.content_security_policy_nonce_generator = lambda do |request|
    request.session.id.to_s.presence || SecureRandom.base64(16)
  end
  config.content_security_policy_nonce_directives = %w[script-src style-src]
end
