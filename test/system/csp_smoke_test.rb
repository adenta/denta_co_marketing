require "application_system_test_case"

class CspSmokeTest < ApplicationSystemTestCase
  setup do
    @existing_visit_ids = Ahoy::Visit.ids
  end

  teardown do
    smoke_test_visit_ids = Ahoy::Visit.where.not(id: @existing_visit_ids).ids
    Ahoy::Event.where(visit_id: smoke_test_visit_ids).delete_all
    Ahoy::Visit.where(id: smoke_test_visit_ids).delete_all
  end

  test "ReactPlayer works across direct and Turbo visits without CSP reports" do
    browser = page.driver.browser
    browser.network.clear(:traffic)

    visit content_post_path("context-engineering-is-only-half")

    assert_selector "youtube-video"
    click_link "Writing"
    click_link "Context Engineering Is Only Half the Battle"
    assert_selector "youtube-video"

    csp_reports = browser.network.traffic.filter_map do |exchange|
      request = exchange.request
      next unless request&.type?(:csp_violation_report) || exchange.url&.end_with?(csp_violation_reports_path)

      exchange.url
    end

    assert_empty csp_reports
  end
end
