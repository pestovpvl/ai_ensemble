module Chat
  class EnsembleOrchestrator
    Result = Struct.new(:agent_messages, :ensemble_message, keyword_init: true)

    def initialize(prompt:, providers:, conversation: [])
      @prompt = prompt.to_s.strip
      @providers = Array(providers)
      @conversation = Array(conversation).map do |message|
        {
          role: message[:role].to_s,
          content: message[:content].to_s
        }
      end
    end

    def call
      return simulator.call if prompt.blank?

      clients = build_clients
      return simulator.call if clients.empty?

      agent_messages = clients.map do |client|
        format_agent_response(
          client.call(
            prompt,
            conversation: conversation,
            system_prompt: "You are a concise AI collaborator. Respond with actionable, structured recommendations."
          )
        )
      end
      final_message = build_ensemble_message(agent_messages, clients.first)

      Result.new(
        agent_messages: agent_messages,
        ensemble_message: final_message
      )
    rescue StandardError => e
      Rails.logger.error("Ensemble orchestrator failed: #{e.message}")
      simulator.call
    end

    private

    attr_reader :prompt, :providers, :conversation

    def build_clients
      providers
        .select { |provider| provider.api_key&.key.present? }
        .map { |provider| ProviderClient.new(provider) }
    end

    def format_agent_response(response)
      decorated_content = <<~TEXT.strip
        [#{response.provider_name} · #{response.model || "model"}]
        #{response.content}
      TEXT
      if response.error.present?
        decorated_content = "#{decorated_content}\n\n⚠️ Ошибка: #{response.error}"
      end

      {
        provider_name: response.provider_name,
        content: decorated_content,
        model: response.model,
        error: response.error
      }
    end

    def build_ensemble_message(agent_messages, aggregator_client)
      summary_prompt = summary_prompt_for(agent_messages)

      if aggregator_client
        response = aggregator_client.call(
          summary_prompt,
          system_prompt: "You are the ensemble orchestrator. Merge agent notes into a single, clear action plan.",
          conversation: conversation
        )

        {
          content: <<~TEXT.strip,
            🤝 #{response.provider_name} (#{response.model || "model"})

            #{response.content}
          TEXT
          provider_name: response.provider_name,
          model: response.model
        }
      else
        {
          content: fallback_summary(agent_messages),
          provider_name: "Orchestrator",
          model: "synthetic"
        }
      end
    rescue StandardError => e
      Rails.logger.error("Ensemble aggregator failed: #{e.message}")
      {
        content: fallback_summary(agent_messages),
        provider_name: "Orchestrator",
        model: "synthetic"
      }
    end

    def summary_prompt_for(agent_messages)
      bullets = agent_messages.map.with_index(1) do |message, index|
        <<~BULLET
          #{index}. Provider: #{message[:provider_name]}
             Model: #{message[:model] || "unknown"}
             Notes: #{message[:content].to_s.strip}
        BULLET
      end.join("\n")

      <<~PROMPT
        User request: "#{prompt}"

        Each agent responded as follows:
        #{bullets}

        Combine the insights into one coherent answer with:
        - A short executive summary.
        - Concrete recommendations (numbered list).
        - Risks or open questions.
        Reply in Russian if the user prompt is Russian, otherwise match the user's language.
      PROMPT
    end

    def fallback_summary(agent_messages)
      intro = "Оркестратор не смог вызвать модель, поэтому собирает ответы вручную.\n"
      insights = agent_messages.map do |message|
        "- #{message[:provider_name]}: #{message[:content].to_s.truncate(140)}"
      end.join("\n")

      <<~TEXT
        #{intro}Запрос: "#{prompt}"

        #{insights}

        Итог: выберите наиболее убедительный путь и зафиксируйте, какие шаги стоит проверить дополнительно.
      TEXT
    end

    def simulator
      @simulator ||= Chat::EnsembleSimulator.new(prompt: prompt, providers: providers)
    end
  end
end
