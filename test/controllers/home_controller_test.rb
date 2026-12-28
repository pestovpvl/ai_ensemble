require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get root_url
    assert_response :success
  end

  test "defaults to English" do
    get root_url
    assert_select "html[lang=en]"
    assert_select "h1", I18n.t("home.index.hero_title", locale: :en)
  end

  test "locale param switches to Russian and is remembered" do
    get root_url(locale: "ru")
    assert_select "html[lang=ru]"
    assert_select "h1", "AI Ensemble — ансамбль моделей, который сам объясняет свои решения."

    get root_url
    assert_select "html[lang=ru]"
  end

  test "falls back to Accept-Language" do
    get root_url, headers: { "Accept-Language" => "ru-RU,ru;q=0.9,en;q=0.8" }
    assert_select "html[lang=ru]"
  end

  test "ignores unsupported locales" do
    get root_url(locale: "xx")
    assert_select "html[lang=en]"
  end
end
