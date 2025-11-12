demo_user = User.find_or_initialize_by(email: "demo@ensemble.ai")

if demo_user.new_record?
  demo_user.password = "password"
  demo_user.password_confirmation = "password"
  demo_user.save!
end

unless demo_user.ai_providers.exists?
  %w[ OpenAI Anthropic Gemini ].each_with_index do |name, index|
    provider = demo_user.ai_providers.create!(
      name: name,
      model_identifier: %w[ gpt-4.1 claude-3.5 gemini-1.5 ][index],
      api_endpoint: "https://api.example.com/#{name.downcase}"
    )
    provider.create_api_key!(key: "demo-#{name.downcase}-key")
  end
end

session = demo_user.chat_sessions.first_or_create!(title: "Демонстрационная сессия")

if session.chat_messages.empty?
  session.chat_messages.create!(role: "user", content: "Как объяснить работу ансамбля клиенту?")
  session.chat_messages.create!(role: "agent", content: "Агент 1: собрал требования и выделил ключевые риски.")
  session.chat_messages.create!(role: "agent", content: "Агент 2: предложил структуру ответа и визуализацию.")
  session.chat_messages.create!(role: "ensemble", content: "Оркестратор: объединил выводы и подготовил единый ответ.")
end
