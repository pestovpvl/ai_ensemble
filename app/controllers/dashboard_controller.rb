class DashboardController < ApplicationController
  before_action :require_login

  def index
    @ai_providers = current_user.ai_providers.includes(:api_key).order(created_at: :desc)
    @chat_sessions = current_user.chat_sessions.includes(:chat_messages).order(updated_at: :desc)
    @latest_messages = current_user.chat_messages.order(created_at: :desc).limit(5)

    @stats = {
      providers: @ai_providers.count,
      sessions: @chat_sessions.count,
      messages: current_user.chat_messages.count
    }
  end
end
