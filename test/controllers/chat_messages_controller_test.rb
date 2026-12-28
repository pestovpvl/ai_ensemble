require "test_helper"

class ChatMessagesControllerTest < ActionDispatch::IntegrationTest
  setup do
    users(:one).ai_providers.destroy_all # no API keys -> offline demo simulator
    log_in_as users(:one)
  end

  test "demo answer follows the current locale" do
    post chat_session_chat_messages_url(chat_sessions(:one), locale: "ru"), params: { chat_message: { content: "Привет" } }
    assert_redirected_to chat_session_url(chat_sessions(:one))
    assert_includes chat_sessions(:one).chat_messages.where(role: "ensemble").last.content, "Оркестратор ансамбля"
  end

  test "demo answer is English by default" do
    post chat_session_chat_messages_url(chat_sessions(:one)), params: { chat_message: { content: "Hello" } }
    assert_includes chat_sessions(:one).chat_messages.where(role: "ensemble").last.content, "Ensemble orchestrator"
  end
end
