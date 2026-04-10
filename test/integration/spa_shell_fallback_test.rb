require "test_helper"

class SpaShellFallbackTest < ActionDispatch::IntegrationTest
  test "serves the spa shell for frontend summary route" do
    get "/summary"

    assert_response :success
    assert_includes response.media_type, "text/html"
    assert_includes response.body, '<div id="app"></div>'
  end

  test "does not hijack missing json requests" do
    get "/summary", as: :json

    assert_response :not_found
  end
end
