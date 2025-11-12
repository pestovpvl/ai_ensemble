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

    def call(prompt, system_prompt: DEFAULT_SYSTEM_PROMPT)
      raise ArgumentError, "prompt can't be blank" if prompt.blank?
      raise ArgumentError, "API key missing for #{provider.name}" if key.blank?

      response_payload = dispatch(prompt, system_prompt)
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

    def dispatch(prompt, system_prompt)
      case vendor
      when :openai
        call_openai(prompt, system_prompt)
      when :anthropic
        call_anthropic(prompt, system_prompt)
      when :gemini
        call_gemini(prompt, system_prompt)
      else
        call_generic(prompt, system_prompt)
      end
    end

    def call_openai(prompt, system_prompt)
      url = provider.api_endpoint.presence || OPENAI_DEFAULT_ENDPOINT
      model = provider.model_identifier.presence || "gpt-4o-mini"

      if responses_api?(url, model)
        body = build_openai_responses_body(model, prompt, system_prompt)
        response = post_json(url, body)
        ensure_success!(response)
        message = extract_openai_responses_text(response)
      else
        body = {
          model: model,
          temperature: 0.25,
          messages: [
            { role: "system", content: system_prompt },
            { role: "user", content: prompt }
          ]
        }
        response = post_json(url, body)
        ensure_success!(response)
        message = response.dig("choices", 0, "message", "content") || "No response from OpenAI"
      end

      { content: message.strip, raw: response }
    end

    def call_anthropic(prompt, system_prompt)
      url = provider.api_endpoint.presence || ANTHROPIC_DEFAULT_ENDPOINT
      body = {
        model: provider.model_identifier.presence || "claude-3-5-sonnet-20241022",
        max_tokens: 800,
        temperature: 0.2,
        messages: [{ role: "user", content: prompt }],
        system: system_prompt
      }

      response = HTTParty.post(
        url,
        headers: default_json_headers.merge(
          "x-api-key" => key,
          "anthropic-version" => "2023-06-01"
        ),
        body: body.to_json,
        timeout: 25
      )

      ensure_success!(response)

      message = response.dig("content", 0, "text") || "No response from Anthropic"
      { content: message.strip, raw: response }
    end

    def call_gemini(prompt, system_prompt)
      model = provider.model_identifier.presence || "gemini-1.5-pro"
      base_url = provider.api_endpoint.presence || GEMINI_DEFAULT_ENDPOINT
      url = "#{base_url}/models/#{model}:generateContent?key=#{key}"

      body = {
        contents: [
          {
            role: "user",
            parts: [
              { text: "#{system_prompt}\n\nUser prompt:\n#{prompt}" }
            ]
          }
        ],
        safetySettings: [],
        generationConfig: { temperature: 0.3 }
      }

      response = HTTParty.post(
        url,
        headers: default_json_headers,
        body: body.to_json,
        timeout: 25
      )

      ensure_success!(response)

      parts = response.dig("candidates", 0, "content", "parts") || []
      text = parts.map { |part| part["text"] }.compact.join("\n")
      text = "No response from Gemini" if text.blank?
      { content: text.strip, raw: response }
    end

    def call_generic(prompt, system_prompt)
      url = provider.api_endpoint.presence || OPENAI_DEFAULT_ENDPOINT

      body = {
        model: provider.model_identifier.presence || "gpt-4o-mini",
        messages: [
          { role: "system", content: system_prompt },
          { role: "user", content: prompt }
        ]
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
        timeout: 25
      )
    end

    def ensure_success!(response)
      return if response.success?

      raise "Provider returned #{response.code}: #{response.body}"
    end

    def responses_api?(url, model)
      url.include?("/responses") || url == OPENAI_RESPONSES_ENDPOINT || model.to_s.start_with?("o")
    end

    def build_openai_responses_body(model, prompt, system_prompt)
      {
        model: model,
        input: [
          {
            role: "system",
            content: [
              { type: "input_text", text: system_prompt }
            ]
          },
          {
            role: "user",
            content: [
              { type: "input_text", text: prompt }
            ]
          }
        ],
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
      "⚠️ #{provider.name}: unable to produce response (#{error.message})."
    end
  end
end
