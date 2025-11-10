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
end
