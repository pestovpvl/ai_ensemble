require "test_helper"

class ChatSessionsControllerTest < ActionDispatch::IntegrationTest
  setup { log_in_as users(:one) }

  test "should get index" do
    get chat_sessions_url
    assert_response :success
  end

  test "should get show" do
    get chat_session_url(chat_sessions(:one))
    assert_response :success
  end

  test "should create session with localized default title" do
    post chat_sessions_url(locale: "ru"), params: { chat_session: { title: "" } }
    assert_redirected_to chat_session_url(ChatSession.last)
    assert_match(/\AСессия #\d+\z/, ChatSession.last.title)
  end

  test "should destroy session" do
    assert_difference("ChatSession.count", -1) do
      delete chat_session_url(chat_sessions(:one))
    end
    assert_redirected_to chat_sessions_url
  end
end
