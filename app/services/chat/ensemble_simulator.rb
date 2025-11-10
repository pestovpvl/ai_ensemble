module Chat
  class EnsembleSimulator
    ProviderSnapshot = Struct.new(:name, :model_identifier, keyword_init: true)
    AgentPersona = Struct.new(:codename, :tone, :focus, :signature, keyword_init: true)

    AGENT_PERSONAS = [
      AgentPersona.new(
        codename: "Системный архитектор",
        tone: "методичный инженер",
        focus: "структура решения",
        signature: "Разложить цель на компоненты и определить ответственность агентов."
      ),
      AgentPersona.new(
        codename: "Продуктовый стратег",
        tone: "деловой прагматик",
        focus: "ценность для пользователя",
        signature: "Связывает технические решения с бизнес-результатом."
      ),
      AgentPersona.new(
        codename: "Наблюдатель качества",
        tone: "педантичный ревьюер",
        focus: "риски и проверяемость",
        signature: "Находит пробелы и добавляет механизмы обратной связи."
      )
    ].freeze

    INSIGHT_PHRASES = [
      "дробим задачу на короткие циклы",
      "фиксируем метрики для каждого агента",
      "прописываем контракты входов/выходов",
      "готовим fallback на случай пустого ответа",
      "оставляем трейсинг всех промежуточных шагов",
      "делаем агрегатор объяснимым"
    ].freeze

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
      active_agents.map.with_index do |provider_snapshot, index|
        persona = AGENT_PERSONAS[index % AGENT_PERSONAS.length]
        compose_agent_message(provider_snapshot, persona, index)
      end
    end

    def compose_agent_message(provider_snapshot, persona, index)
      focus_phrase = "#{persona.focus.capitalize}: #{persona.signature}"
      insight = insight_for(provider_snapshot, index)

      content = <<~TEXT
        [#{provider_snapshot.name} · #{persona.codename}]
        Модель: #{provider_snapshot.model_identifier}. #{persona.tone.capitalize} взгляд на запрос: "#{prompt_preview(90)}".

        1. #{focus_phrase}
        2. Тактический шаг: #{insight}.
        3. Результат для пользователя: чёткое разделение обязанностей и обратная связь по каждому агенту.

        → Вердикт агента: держим основной поток решений асинхронно, а агрегатор
        прогоняет короткий sanity-check перед тем как отдать общий ответ.
      TEXT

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

      <<~TEXT
        🤝 Оркестратор ансамбля
        Запрос: "#{prompt_preview(140)}"

        #{bullets}

        Общий план:
        1. Синхронизировать агентов через очередь задач и контракты ответов.
        2. Оставить агрегатору роль редактора: он сравнивает версии, выписывает общие инсайты и отправляет итог.
        3. Хранить историю обмена, чтобы следующий цикл мог переиспользовать выводы.

        Пользователь получит собранный ответ и прозрачный отчёт о том, как пришли к решению.
      TEXT
    end

    def active_agents
      list = providers.presence || fallback_providers
      list.map do |provider|
        ProviderSnapshot.new(
          name: provider.name || "Анонимный провайдер",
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
      return "без запроса" if prompt.blank?

      prompt.length > limit ? "#{prompt[0...limit]}…" : prompt
    end

    def insight_for(provider_snapshot, index)
      hash_seed = provider_snapshot.name.bytes.sum + provider_snapshot.model_identifier.bytes.sum + index
      INSIGHT_PHRASES[hash_seed % INSIGHT_PHRASES.size]
    end
  end
end
