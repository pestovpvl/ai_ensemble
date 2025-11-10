class ChatSessionsController < ApplicationController
  before_action :require_login
  before_action :set_chat_session, only: %i[show destroy]

  def index
    @chat_sessions = current_user.chat_sessions.includes(:chat_messages).order(updated_at: :desc)
    @new_chat_session = current_user.chat_sessions.build
  end

  def show
    @chat_message = ChatMessage.new
    @messages = @chat_session.chat_messages.chronologically
  end

  def create
    @new_chat_session = current_user.chat_sessions.build(chat_session_params)

    if @new_chat_session.save
      redirect_to chat_session_path(@new_chat_session), notice: "Новая сессия создана."
    else
      @chat_sessions = current_user.chat_sessions.includes(:chat_messages).order(updated_at: :desc)
      render :index, status: :unprocessable_entity
    end
  end

  def destroy
    @chat_session.destroy
    redirect_to chat_sessions_path, notice: "Сессия удалена."
  end

  private

  def set_chat_session
    @chat_session = current_user.chat_sessions.find(params[:id])
  end

  def chat_session_params
    params.require(:chat_session).permit(:title)
  end
end
