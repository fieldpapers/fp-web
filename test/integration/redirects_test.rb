require "test_helper"

class RedirectsTest < ActionDispatch::IntegrationTest
  test "redirects www subdomain to apex domain" do
    get "https://www.fieldpapers.org/atlases"

    assert_response :moved_permanently
    assert_equal "https://fieldpapers.org/atlases", response.location
  end
end
