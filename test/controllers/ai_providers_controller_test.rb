require "test_helper"

class AiProvidersControllerTest < ActionDispatch::IntegrationTest
  setup { log_in_as users(:one) }

  test "should get index" do
    get ai_providers_url
    assert_response :success
  end

  test "should get new" do
    get new_ai_provider_url
    assert_response :success
  end

  test "should create provider" do
    assert_difference("AiProvider.count") do
      post ai_providers_url, params: { ai_provider: { name: "OpenAI", model_identifier: "gpt-4o", api_key_attributes: { key: "sk-1" } } }
    end
    assert_redirected_to ai_providers_url
    assert_equal I18n.t("flash.provider_created"), flash[:notice]
  end

  test "should destroy provider" do
    assert_difference("AiProvider.count", -1) do
      delete ai_provider_url(ai_providers(:one))
    end
    assert_redirected_to ai_providers_url
  end
end
