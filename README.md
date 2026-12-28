# AI Ensemble

Ask one question and get answers from several language models at once: OpenAI, Anthropic and Gemini. AI Ensemble shows each model's reply side by side, then merges them into one combined answer that explains where the models agree and where they differ.

![Chat session](docs/screenshot-home.webp)

## How it works

1. You add AI providers (name, model, endpoint, API key) on the **Providers** page.
2. In a chat session, your prompt and the conversation history go to every provider that has a key.
3. `Chat::ProviderClient` speaks each API's format: OpenAI Chat Completions and Responses, Anthropic Messages, Gemini `generateContent`, plus a generic OpenAI-compatible endpoint.
4. `Chat::EnsembleOrchestrator` collects the replies and asks the first provider to merge them into one action plan.
5. If no provider has a key, or a request fails, `Chat::EnsembleSimulator` returns a prepared demo answer, so the interface still works without keys. The demo answer is not marked as simulated in the UI.

![Providers](docs/screenshot-providers.webp)

The interface is available in English and Russian (EN / RU switch in the top bar).

## Stack

Ruby 3.3 · Rails 8 · SQLite · Hotwire (Turbo, Stimulus) · Solid Queue / Cache / Cable · Docker · Kamal

## Run locally

```sh
bin/setup        # installs gems, prepares the database
bin/rails db:seed
bin/dev
```

Open http://localhost:3000 and sign in as `demo@ensemble.ai` / `password`. The seeded providers have placeholder keys and endpoints: replace them with real ones under **Providers** to get real answers.

## Notes

- API keys are stored in the app database and shown masked in the interface. This is a personal project meant to run locally, not a multi-tenant service.
- CI runs Brakeman, `importmap audit`, RuboCop and the test suite.

## Author

Pavel Pestov · [pavelpestov.com](https://pavelpestov.com/projects/ai-ensemble/)
