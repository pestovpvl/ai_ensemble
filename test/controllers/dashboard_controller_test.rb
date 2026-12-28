require "test_helper"

class DashboardControllerTest < ActionDispatch::IntegrationTest
  test "redirects guests to login" do
    get dashboard_url
    assert_redirected_to login_url
    assert_equal I18n.t("flash.login_required"), flash[:alert]
  end

  test "should get index" do
    log_in_as users(:one)
    get dashboard_url
    assert_response :success
  end
end
