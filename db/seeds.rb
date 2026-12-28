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

session = demo_user.chat_sessions.first_or_create!(title: "Demo session")

if session.chat_messages.empty?
  session.chat_messages.create!(role: "user", content: "How do I explain the ensemble to a client?")
  session.chat_messages.create!(role: "agent", content: "Agent 1: gathered requirements and highlighted key risks.")
  session.chat_messages.create!(role: "agent", content: "Agent 2: proposed an answer structure and a visualization.")
  session.chat_messages.create!(role: "ensemble", content: "Orchestrator: merged the findings into a single answer.")
end
