class ChatMessagesController < ApplicationController
  before_action :require_login
  before_action :set_chat_session

  def create
    @chat_message = @chat_session.chat_messages.new(chat_message_params.merge(role: "user"))

    if @chat_message.save
      if orchestrate_ensemble
        flash[:notice] ||= "Ансамбль ответил."
      end
      redirect_to chat_session_path(@chat_session)
    else
      @messages = @chat_session.chat_messages.chronologically
      render "chat_sessions/show", status: :unprocessable_entity
    end
  end

  private

  def set_chat_session
    @chat_session = current_user.chat_sessions.find(params[:chat_session_id])
  end

  def chat_message_params
    params.require(:chat_message).permit(:content)
  end

  def orchestrate_ensemble
    orchestrator = Chat::EnsembleOrchestrator.new(
      prompt: @chat_message.content,
      conversation: @chat_session.chat_messages.chronologically.map { |msg| { role: msg.role, content: msg.content } },
      providers: current_user.ai_providers
    )

    result = orchestrator.call

    Array(result[:agent_messages]).each do |agent_message|
      @chat_session.chat_messages.create!(
        role: "agent",
        content: agent_message[:content]
      )
    end

    @chat_session.chat_messages.create!(
      role: "ensemble",
      content: result[:ensemble_message][:content]
    )
    true
  rescue StandardError => e
    Rails.logger.error("Ensemble simulator failed: #{e.message}")
    flash[:alert] = "Не удалось сгенерировать ответ ансамбля, попробуйте ещё раз."
    false
  end
end
