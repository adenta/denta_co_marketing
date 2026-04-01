require "json"
require "net/http"

module Cloudflare
  class TurnstileWidget
    API_BASE = "https://api.cloudflare.com/client/v4".freeze

    def initialize(account_id:, api_token:, name:, domains:, mode: "managed", sitekey: nil)
      @account_id = account_id
      @api_token = api_token
      @name = name
      @domains = Array(domains).map(&:to_s).map(&:strip).reject(&:blank?)
      @mode = mode
      @sitekey = sitekey
    end

    attr_reader :account_id, :api_token, :domains, :mode, :name, :sitekey

    def payload
      {
        name:,
        mode:,
        domains:,
      }
    end

    def apply!
      raise ArgumentError, "CLOUDFLARE_ACCOUNT_ID is required" if account_id.blank?
      raise ArgumentError, "CLOUDFLARE_API_TOKEN is required" if api_token.blank?
      raise ArgumentError, "At least one Turnstile domain is required" if domains.empty?

      request = request_for_target
      request.body = JSON.dump(payload)

      response = Net::HTTP.start(request.uri.hostname, request.uri.port, use_ssl: true) do |http|
        http.request(request)
      end

      parse_response(response)
    end

    private
      def request_for_target
        uri = if sitekey.present?
          URI("#{API_BASE}/accounts/#{account_id}/challenges/widgets/#{sitekey}")
        else
          URI("#{API_BASE}/accounts/#{account_id}/challenges/widgets")
        end

        request = sitekey.present? ? Net::HTTP::Put.new(uri) : Net::HTTP::Post.new(uri)
        request["Authorization"] = "Bearer #{api_token}"
        request["Content-Type"] = "application/json"
        request["Accept"] = "application/json"
        request
      end

      def parse_response(response)
        parsed_body = response.body.present? ? JSON.parse(response.body) : {}
        return parsed_body.fetch("result", parsed_body) if response.is_a?(Net::HTTPSuccess) && parsed_body["success"] != false

        message = parsed_body["errors"]&.map { |error| error["message"] }.presence&.join(", ")
        message ||= parsed_body["messages"]&.map { |entry| entry["message"] }.presence&.join(", ")
        message ||= parsed_body.inspect
        raise "Cloudflare Turnstile widget update failed (HTTP #{response.code}): #{message}"
      end
  end
end
