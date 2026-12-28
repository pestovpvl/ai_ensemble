module ChatMessagesHelper
  def message_role_label(message)
    t("roles.#{message.role}", default: message.role.to_s)
  end

  def message_timestamp(time)
    l(time, format: :short_stamp)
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
