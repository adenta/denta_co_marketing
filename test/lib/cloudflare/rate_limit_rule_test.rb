require "test_helper"

class Cloudflare::RateLimitRuleTest < ActiveSupport::TestCase
  test "apply creates a ruleset when one does not exist" do
    rule = Cloudflare::RateLimitRule.new(
      zone_id: "zone-123",
      api_token: "token-123",
      name: "Denta blog subscriptions",
      path: "/api/v1/blog_subscriptions",
    )
    requests = []
    responses = [
      build_response({ success: true, result: [] }),
      build_response({ success: true, result: { "id" => "ruleset-123" } }),
    ]

    with_stubbed_singleton_method(Net::HTTP, :start, fake_http_start(responses, requests)) do
      result = rule.apply!

      assert_equal "ruleset-123", result["id"]
    end

    assert_instance_of Net::HTTP::Get, requests.fetch(0)
    assert_instance_of Net::HTTP::Post, requests.fetch(1)
    assert_equal "/client/v4/zones/zone-123/rulesets", requests.fetch(1).path
  end

  test "apply updates an existing ruleset" do
    rule = Cloudflare::RateLimitRule.new(
      zone_id: "zone-123",
      api_token: "token-123",
      name: "Denta blog subscriptions",
      path: "/api/v1/blog_subscriptions",
    )
    requests = []
    responses = [
      build_response({
        success: true,
        result: [ { "id" => "ruleset-123", "phase" => "http_ratelimit", "name" => "Denta blog subscriptions" } ],
      }),
      build_response({ success: true, result: { "id" => "ruleset-123" } }),
    ]

    with_stubbed_singleton_method(Net::HTTP, :start, fake_http_start(responses, requests)) do
      result = rule.apply!

      assert_equal "ruleset-123", result["id"]
    end

    assert_instance_of Net::HTTP::Put, requests.fetch(1)
    assert_equal "/client/v4/zones/zone-123/rulesets/ruleset-123", requests.fetch(1).path
  end

  private
    def fake_http_start(responses, requests)
      test_case = self

      lambda do |_host, _port, use_ssl:, &block|
        test_case.assert use_ssl

        block.call(
          Class.new do
            define_method(:initialize) { |http_responses, collected_requests| @http_responses = http_responses; @collected_requests = collected_requests }
            define_method(:request) do |request|
              @collected_requests << request
              @http_responses.shift
            end
          end.new(responses, requests),
        )
      end
    end

    def build_response(payload, response_class: Net::HTTPOK, code: "200")
      response = response_class.new("1.1", code, "OK")
      response.instance_variable_set(:@read, true)
      response.instance_variable_set(:@body, JSON.dump(payload))
      response
    end
end
