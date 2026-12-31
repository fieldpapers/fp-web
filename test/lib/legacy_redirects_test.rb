require "test_helper"
require "legacy_redirects"

class LegacyRedirectsTest < ActiveSupport::TestCase
  setup do
    @app = LegacyRedirects.new(->(_env) { [200, { "content-type" => "text/plain" }, ["ok"]] })
  end

  def request_for(path)
    Rack::MockRequest.new(@app).get(path)
  end

  test "redirects legacy PHP endpoints" do
    {
      "/atlas.php?id=abc12345%2FA1" => "/atlases/abc12345/A1",
      "/atlas.php?id=abc12345/A1" => "/atlases/abc12345/A1",
      "/atlas.php?id=abc12345" => "/atlases/abc12345",
      "/atlas.php" => "/atlases",
      "/atlases.php?page=2" => "/atlases?page=2",
      "/atlases.php" => "/atlases",
      "/snapshot.php?id=snap0001" => "/snapshots/snap0001",
      "/snapshot.php" => "/snapshots",
      "/snapshots.php?page=3" => "/snapshots?page=3",
      "/files/prints/abc12345/atlas.pdf" => "http://s3.amazonaws.com/files.fieldpapers.org/atlases/abc12345/atlas.pdf",
      "/files/scans/snap0001/scan.jpg" => "http://s3.amazonaws.com/files.fieldpapers.org/snapshots/snap0001/scan.jpg",
    }.each do |from, to|
      res = request_for(from)
      assert_equal 301, res.status, from
      assert_equal to, res.headers["location"], from
    end
  end

  test "passes through non-legacy paths" do
    res = request_for("/atlases")
    assert_equal 200, res.status
    assert_equal "ok", res.body
  end
end
