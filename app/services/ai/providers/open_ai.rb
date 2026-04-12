require "json"
require "net/http"

module Ai
  module Providers
    class OpenAi
      ENDPOINT = URI("https://api.openai.com/v1/chat/completions")

      def initialize(model_name:)
        @model_name = model_name.presence
      end

      def generate(run_type:, context:, instructions:)
        raise Ai::Provider::Error, "OPENAI_API_KEY is not configured" if api_key.blank?
        raise Ai::Provider::Error, "AI model name is required for the OpenAI provider" if @model_name.blank?

        http = Net::HTTP.new(endpoint.host, endpoint.port)
        http.use_ssl = true

        request = Net::HTTP::Post.new(endpoint.request_uri, request_headers)
        request.body = JSON.generate(
          model: @model_name,
          response_format: { type: "json_object" },
          messages: [
            { role: "system", content: system_prompt(run_type, instructions) },
            { role: "user", content: JSON.pretty_generate(context) }
          ]
        )

        response = http.request(request)
        parsed = JSON.parse(response.body)

        unless response.is_a?(Net::HTTPSuccess)
          raise Ai::Provider::Error, parsed.dig("error", "message").presence || "OpenAI request failed"
        end

        JSON.parse(parsed.dig("choices", 0, "message", "content").to_s)
      rescue JSON::ParserError => error
        raise Ai::Provider::Error, "OpenAI returned invalid JSON: #{error.message}"
      end

      private

      def api_key
        ENV["OPENAI_API_KEY"].presence || Rails.application.credentials.dig(:openai, :api_key)
      end

      def endpoint
        ENV["OPENAI_API_BASE_URL"].present? ? URI(ENV["OPENAI_API_BASE_URL"]) : ENDPOINT
      end

      def request_headers
        {
          "Authorization" => "Bearer #{api_key}",
          "Content-Type" => "application/json"
        }
      end

      def system_prompt(run_type, instructions)
        <<~PROMPT
          You are the AI operations layer for Dossier.
          Return strict JSON shaped like {"suggestions":[{"suggestion_type":"digest","title":"...","summary":"...","confidence":0.5,"payload":{}}]}.
          Do not include prose outside JSON.
          Run type: #{run_type}
          #{instructions}
        PROMPT
      end
    end
  end
end
