module ChatMessagesHelper
  ROLE_LABELS = {
    "user" => "Пользователь",
    "agent" => "Агент",
    "ensemble" => "Оркестратор",
    "system" => "Система"
  }.freeze

  def message_role_label(message)
    ROLE_LABELS.fetch(message.role, message.role)
  end

  def agent_summary_title(message)
    first_line = message.content.to_s.lines.first.to_s.strip
    if first_line.start_with?("[") && first_line.end_with?("]")
      first_line.delete_prefix("[").delete_suffix("]")
    else
      message_role_label(message)
    end
  end

  def agent_message_state(message)
    message.content.to_s.include?("⚠️") ? "error" : "success"
  end

  def agent_message_css(message)
    "message--agent-#{agent_message_state(message)}"
  end
end
