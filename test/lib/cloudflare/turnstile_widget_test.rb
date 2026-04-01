require "test_helper"

class Cloudflare::TurnstileWidgetTest < ActiveSupport::TestCase
  test "apply creates a widget when no sitekey is provided" do
    widget = Cloudflare::TurnstileWidget.new(
      account_id: "acct-123",
      api_token: "token-123",
      name: "Denta blog subscriptions",
      domains: [ "denta.co" ],
    )
    requests = []
    response = build_response({
      success: true,
      result: {
        "sitekey" => "sitekey-123",
        "secret" => "secret-123",
      },
    })

    with_stubbed_singleton_method(Net::HTTP, :start, fake_http_start(response, requests)) do
      result = widget.apply!

      assert_equal "sitekey-123", result["sitekey"]
    end

    request = requests.fetch(0)
    assert_instance_of Net::HTTP::Post, request
    assert_equal "/client/v4/accounts/acct-123/challenges/widgets", request.path
    assert_equal(
      {
        "name" => "Denta blog subscriptions",
        "mode" => "managed",
        "domains" => [ "denta.co" ],
      },
      JSON.parse(request.body),
    )
  end

  test "apply raises when Cloudflare returns an error" do
    widget = Cloudflare::TurnstileWidget.new(
      account_id: "acct-123",
      api_token: "token-123",
      name: "Denta blog subscriptions",
      domains: [ "denta.co" ],
    )
    response = build_response({
      success: false,
      errors: [ { "message" => "Invalid account" } ],
    }, response_class: Net::HTTPBadRequest, code: "400")

    with_stubbed_singleton_method(Net::HTTP, :start, fake_http_start(response, [])) do
      error = assert_raises(RuntimeError) { widget.apply! }

      assert_includes error.message, "Invalid account"
    end
  end

  private
    def fake_http_start(response, requests)
      test_case = self

      lambda do |_host, _port, use_ssl:, &block|
        test_case.assert use_ssl

        block.call(
          Class.new do
            define_method(:initialize) { |http_response, collected_requests| @http_response = http_response; @collected_requests = collected_requests }
            define_method(:request) do |request|
              @collected_requests << request
              @http_response
            end
          end.new(response, requests),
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
