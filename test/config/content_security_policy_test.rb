require "test_helper"
require "base64"
require "digest"
require "json"

class ContentSecurityPolicyTest < ActiveSupport::TestCase
  test "Turbo progress-bar style hash matches the installed dependency" do
    package = package_json("@hotwired/turbo")
    source = dependency_file("@hotwired/turbo", "dist/turbo.es2017-esm.js")
    template = source.match(/static get defaultCSS\(\) \{\s+return unindent`(?<css>.*?)`\s+\}/m)[:css]
    css = unindent(
      template
        .gsub("${ProgressBar.animationDuration}", "300")
        .gsub("${ProgressBar.animationDuration / 2}", "150")
    )

    assert_equal "8.0.23", package.fetch("version")
    assert_equal ContentSecurityPolicy::TURBO_PROGRESS_BAR_STYLE_HASH, csp_hash(css)
  end

  test "YouTube video element style hash matches the installed dependency" do
    package = package_json("youtube-video-element")
    source = dependency_file("youtube-video-element", "dist/youtube-video-element.js")
    css = source.match(/function getTemplateHTML.*?<style>(?<css>.*?)<\/style>/m)[:css]

    assert_equal "1.9.0", package.fetch("version")
    assert_equal ContentSecurityPolicy::YOUTUBE_VIDEO_ELEMENT_STYLE_HASH, csp_hash(css)
  end

  private

  def package_json(package)
    JSON.parse(dependency_file(package, "package.json"))
  end

  def dependency_file(package, path)
    Rails.root.join("node_modules", package, path).read
  end

  def unindent(template)
    lines = template.sub(/\A\n/, "").split("\n", -1)
    indent = lines.first[/\A\s+/].to_s.length

    lines.map { |line| line[indent..] }.join("\n")
  end

  def csp_hash(content)
    digest = Base64.strict_encode64(Digest::SHA256.digest(content))
    "'sha256-#{digest}'"
  end
end
