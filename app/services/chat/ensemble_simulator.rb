module Chat
  class EnsembleSimulator
    ProviderSnapshot = Struct.new(:name, :model_identifier, keyword_init: true)
    AgentPersona = Struct.new(:codename, :tone, :focus, :signature, keyword_init: true)

    def initialize(prompt:, providers:)
      @prompt = prompt.to_s.strip
      @providers = providers
    end

    def call
      agent_messages = build_agent_messages

      {
        agent_messages: agent_messages,
        ensemble_message: {
          content: build_ensemble_message(agent_messages)
        }
      }
    end

    private

    attr_reader :prompt, :providers

    def build_agent_messages
      personas = agent_personas
      active_agents.map.with_index do |provider_snapshot, index|
        persona = personas[index % personas.length]
        compose_agent_message(provider_snapshot, persona, index)
      end
    end

    def agent_personas
      I18n.t("chat.simulator.personas").map { |attrs| AgentPersona.new(**attrs) }
    end

    def insight_phrases
      I18n.t("chat.simulator.insights")
    end

    def compose_agent_message(provider_snapshot, persona, index)
      focus_phrase = "#{persona.focus.capitalize}: #{persona.signature}"
      insight = insight_for(provider_snapshot, index)

      content = I18n.t(
        "chat.simulator.agent_message",
        provider: provider_snapshot.name,
        codename: persona.codename,
        model: provider_snapshot.model_identifier,
        tone: persona.tone.capitalize,
        prompt: prompt_preview(90),
        focus: focus_phrase,
        insight: insight
      )

      {
        provider_name: provider_snapshot.name,
        content: content,
        takeaway: "#{persona.codename}: #{insight}"
      }
    end

    def build_ensemble_message(agent_messages)
      bullets = agent_messages.map do |message|
        "- #{message[:provider_name]}: #{message[:takeaway]}"
      end.join("\n")

      I18n.t("chat.simulator.ensemble_message", prompt: prompt_preview(140), bullets: bullets)
    end

    def active_agents
      list = providers.presence || fallback_providers
      list.map do |provider|
        ProviderSnapshot.new(
          name: provider.name || I18n.t("chat.simulator.anonymous_provider"),
          model_identifier: provider.model_identifier.presence || "custom-model"
        )
      end
    end

    def fallback_providers
      [
        { name: "OpenAI", model_identifier: "gpt-4.1-mini" },
        { name: "Anthropic", model_identifier: "claude-3.5-sonnet" },
        { name: "Gemini", model_identifier: "1.5-pro" }
      ].map { |attrs| ProviderSnapshot.new(**attrs) }
    end

    def prompt_preview(limit)
      return I18n.t("chat.simulator.empty_prompt") if prompt.blank?

      prompt.length > limit ? "#{prompt[0...limit]}…" : prompt
    end

    def insight_for(provider_snapshot, index)
      hash_seed = provider_snapshot.name.bytes.sum + provider_snapshot.model_identifier.bytes.sum + index
      phrases = insight_phrases
      phrases[hash_seed % phrases.size]
    end
  end
end
