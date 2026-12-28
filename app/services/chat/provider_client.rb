require "httparty"

module Chat
  class ProviderClient
    DEFAULT_SYSTEM_PROMPT = "You are a concise AI collaborator. Respond with actionable, structured recommendations."
    OPENAI_DEFAULT_ENDPOINT = "https://api.openai.com/v1/chat/completions".freeze
    OPENAI_RESPONSES_ENDPOINT = "https://api.openai.com/v1/responses".freeze
    ANTHROPIC_DEFAULT_ENDPOINT = "https://api.anthropic.com/v1/messages".freeze
    GEMINI_DEFAULT_ENDPOINT = "https://generativelanguage.googleapis.com/v1beta".freeze

    Response = Struct.new(:provider_name, :model, :content, :raw, :error, keyword_init: true)

    def initialize(provider)
      @provider = provider
      @key = provider.api_key&.key.to_s
    end

    def call(prompt, system_prompt: DEFAULT_SYSTEM_PROMPT, conversation: [])
      raise ArgumentError, "prompt can't be blank" if prompt.blank?
      raise ArgumentError, "API key missing for #{provider.name}" if key.blank?

      normalized_conversation = normalize_conversation(conversation, prompt)

      response_payload = dispatch(prompt, system_prompt, normalized_conversation)
      Response.new(
        provider_name: provider.name,
        model: provider.model_identifier,
        content: response_payload[:content],
        raw: response_payload[:raw]
      )
    rescue StandardError => e
      Rails.logger.error("ProviderClient error (#{provider.name}): #{e.message}")
      Response.new(
        provider_name: provider.name,
        model: provider.model_identifier,
        content: fallback_message(e),
        raw: {},
        error: e.message
      )
    end

    private

    attr_reader :provider, :key

    def dispatch(_prompt, system_prompt, conversation)
      case vendor
      when :openai
        call_openai(system_prompt, conversation)
      when :anthropic
        call_anthropic(system_prompt, conversation)
      when :gemini
        call_gemini(system_prompt, conversation)
      else
        call_generic(system_prompt, conversation)
      end
    end

    def call_openai(system_prompt, conversation)
      url = provider.api_endpoint.presence || OPENAI_DEFAULT_ENDPOINT
      model = provider.model_identifier.presence || "gpt-4o-mini"

      if responses_api?(url, model)
        body = build_openai_responses_body(model, system_prompt, conversation)
        response = post_json(url, body)
        ensure_success!(response)
        message = extract_openai_responses_text(response)
      else
        body = {
          model: model,
          temperature: 0.25,
          messages: build_openai_messages(system_prompt, conversation)
        }
        response = post_json(url, body)
        ensure_success!(response)
        message = response.dig("choices", 0, "message", "content") || "No response from OpenAI"
      end

      { content: message.strip, raw: response }
    end

    def call_anthropic(system_prompt, conversation)
      url = provider.api_endpoint.presence || ANTHROPIC_DEFAULT_ENDPOINT
      body = {
        model: provider.model_identifier.presence || "claude-3-5-sonnet-20241022",
        max_tokens: 800,
        temperature: 0.2,
        messages: build_anthropic_messages(conversation),
        system: system_prompt
      }

      response = HTTParty.post(
        url,
        headers: default_json_headers.merge(
          "x-api-key" => key,
          "anthropic-version" => "2023-06-01"
        ),
        body: body.to_json,
        timeout: 45
      )

      ensure_success!(response)

      message = response.dig("content", 0, "text") || "No response from Anthropic"
      { content: message.strip, raw: response }
    end

    def call_gemini(system_prompt, conversation)
      model = provider.model_identifier.presence || "gemini-1.5-pro"
      base_url = provider.api_endpoint.presence || GEMINI_DEFAULT_ENDPOINT
      url = "#{base_url}/models/#{model}:generateContent?key=#{key}"

      body = {
        contents: build_gemini_contents(system_prompt, conversation),
        safetySettings: [],
        generationConfig: { temperature: 0.3 }
      }

      response = HTTParty.post(
        url,
        headers: default_json_headers,
        body: body.to_json,
        timeout: 45
      )

      ensure_success!(response)

      parts = response.dig("candidates", 0, "content", "parts") || []
      text = parts.map { |part| part["text"] }.compact.join("\n")
      text = "No response from Gemini" if text.blank?
      { content: text.strip, raw: response }
    end

    def call_generic(system_prompt, conversation)
      url = provider.api_endpoint.presence || OPENAI_DEFAULT_ENDPOINT

      body = {
        model: provider.model_identifier.presence || "gpt-4o-mini",
        messages: build_openai_messages(system_prompt, conversation)
      }

      response = post_json(url, body)
      ensure_success!(response)
      message = response.dig("choices", 0, "message", "content") || "Generic provider returned empty response."
      { content: message.strip, raw: response }
    end

    def post_json(url, body)
      HTTParty.post(
        url,
        headers: default_json_headers.merge("Authorization" => "Bearer #{key}"),
        body: body.to_json,
        timeout: 45
      )
    end

  def ensure_success!(response)
      return if response.success?

      raise "Provider returned #{response.code}: #{response.body}"
    end

    def responses_api?(url, model)
      url.include?("/responses") || url == OPENAI_RESPONSES_ENDPOINT || model.to_s.start_with?("o")
    end

    def build_openai_responses_body(model, system_prompt, conversation)
      {
        model: model,
        input: build_responses_input(system_prompt, conversation),
        temperature: 0.2
      }
    end

    def extract_openai_responses_text(response)
      output_nodes = response["output"]
      return "No response from OpenAI" unless output_nodes.is_a?(Array)

      texts = output_nodes.flat_map do |node|
        next [] unless node.is_a?(Hash)

        content_nodes = node["content"]
        Array(content_nodes).map { |content| content["text"] }.compact
      end

      return "No response from OpenAI" if texts.empty?

      texts.join("\n\n")
    end

    def normalize_conversation(conversation, prompt)
      normalized = Array(conversation).map do |message|
        content = message[:content].to_s.strip
        next if content.blank?

        {
          role: (message[:role].presence || "user").to_s,
          content: content
        }
      end.compact

      return normalized unless normalized.empty?

      [ { role: "user", content: prompt } ]
    end

    def build_openai_messages(system_prompt, conversation)
      messages = []
      messages << { role: "system", content: system_prompt } if system_prompt.present?
      conversation.each do |message|
        messages << {
          role: map_role_for_openai(message[:role]),
          content: message[:content]
        }
      end
      messages
    end

    def build_responses_input(system_prompt, conversation)
      input = []
      if system_prompt.present?
        input << {
          role: "system",
          content: [ { type: "input_text", text: system_prompt } ]
        }
      end
      conversation.each do |message|
        input << {
          role: map_role_for_openai(message[:role]),
          content: [
            {
              type: responses_content_type(message[:role]),
              text: message[:content]
            }
          ]
        }
      end
      input
    end

    def responses_content_type(role)
      role == "user" || role == "system" ? "input_text" : "output_text"
    end

    def build_anthropic_messages(conversation)
      entries = conversation.map do |message|
        next if message[:role] == "system"

        {
          role: message[:role] == "user" ? "user" : "assistant",
          content: message[:content]
        }
      end.compact

      if entries.empty?
        last_message = conversation.last || { role: "user", content: "" }
        entries << {
          role: last_message[:role] == "user" ? "user" : "assistant",
          content: last_message[:content]
        }
      end

      entries
    end

    def build_gemini_contents(system_prompt, conversation)
      contents = []
      if system_prompt.present?
        contents << {
          role: "user",
          parts: [ { text: "System instructions: #{system_prompt}" } ]
        }
      end

      conversation.each do |message|
        contents << {
          role: gemini_role(message[:role]),
          parts: [ { text: message[:content] } ]
        }
      end

      contents
    end

    def gemini_role(role)
      role == "user" ? "user" : "model"
    end

    def map_role_for_openai(role)
      case role
      when "user" then "user"
      when "system" then "system"
      else "assistant"
      end
    end

    def vendor
      return :openai if provider.name.to_s.downcase.include?("openai")
      return :anthropic if provider.name.to_s.downcase.include?("anthropic") || provider.model_identifier.to_s.include?("claude")
      return :gemini if provider.name.to_s.downcase.include?("gemini") || provider.model_identifier.to_s.include?("gemini")

      :generic
    end

    def default_json_headers
      {
        "Content-Type" => "application/json",
        "Accept" => "application/json"
      }
    end

    def fallback_message(error)
      I18n.t("chat.provider_unavailable", name: provider.name, error: error.message)
    end
  end
end
