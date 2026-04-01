require "json"
require "net/http"

module Cloudflare
  class RateLimitRule
    API_BASE = "https://api.cloudflare.com/client/v4".freeze

    def initialize(zone_id:, api_token:, name:, path:, requests_per_period: 5, period: 60, mitigation_timeout: 600)
      @zone_id = zone_id
      @api_token = api_token
      @name = name
      @path = path
      @requests_per_period = requests_per_period
      @period = period
      @mitigation_timeout = mitigation_timeout
    end

    attr_reader :api_token, :mitigation_timeout, :name, :path, :period, :requests_per_period, :zone_id

    def rule_payload
      {
        description: name,
        expression: %((http.request.method eq "POST" and http.request.uri.path eq "#{path}")),
        action: "block",
        enabled: true,
        ratelimit: {
          characteristics: [ "ip.src" ],
          period:,
          requests_per_period:,
          mitigation_timeout:,
        },
      }
    end

    def ruleset_payload
      {
        name:,
        kind: "zone",
        phase: "http_ratelimit",
        rules: [ rule_payload ],
      }
    end

    def apply!
      raise ArgumentError, "CLOUDFLARE_ZONE_ID is required" if zone_id.blank?
      raise ArgumentError, "CLOUDFLARE_API_TOKEN is required" if api_token.blank?

      existing_ruleset = find_existing_ruleset
      response = if existing_ruleset
        update_ruleset(existing_ruleset.fetch("id"))
      else
        create_ruleset
      end

      parse_response(response)
    end

    private
      def find_existing_ruleset
        request = Net::HTTP::Get.new(URI("#{API_BASE}/zones/#{zone_id}/rulesets"))
        authorize!(request)

        response = Net::HTTP.start(request.uri.hostname, request.uri.port, use_ssl: true) do |http|
          http.request(request)
        end
        parsed_body = parse_response(response)
        Array(parsed_body).find do |ruleset|
          ruleset["phase"] == "http_ratelimit" && ruleset["name"] == name
        end
      end

      def create_ruleset
        request = Net::HTTP::Post.new(URI("#{API_BASE}/zones/#{zone_id}/rulesets"))
        authorize!(request)
        request.body = JSON.dump(ruleset_payload)

        Net::HTTP.start(request.uri.hostname, request.uri.port, use_ssl: true) do |http|
          http.request(request)
        end
      end

      def update_ruleset(ruleset_id)
        request = Net::HTTP::Put.new(URI("#{API_BASE}/zones/#{zone_id}/rulesets/#{ruleset_id}"))
        authorize!(request)
        request.body = JSON.dump(ruleset_payload)

        Net::HTTP.start(request.uri.hostname, request.uri.port, use_ssl: true) do |http|
          http.request(request)
        end
      end

      def authorize!(request)
        request["Authorization"] = "Bearer #{api_token}"
        request["Content-Type"] = "application/json"
        request["Accept"] = "application/json"
      end

      def parse_response(response)
        parsed_body = response.body.present? ? JSON.parse(response.body) : {}
        return parsed_body.fetch("result", parsed_body) if response.is_a?(Net::HTTPSuccess) && parsed_body["success"] != false

        message = parsed_body["errors"]&.map { |error| error["message"] }.presence&.join(", ")
        message ||= parsed_body["messages"]&.map { |entry| entry["message"] }.presence&.join(", ")
        message ||= parsed_body.inspect
        raise "Cloudflare rate limit update failed (HTTP #{response.code}): #{message}"
      end
  end
end
