require "json"
require "net/http"

module Ai
  module Providers
    class OpenAi
      ENDPOINT = URI("https://api.openai.com/v1/chat/completions")

      def initialize(model_name:, api_key: nil, endpoint: nil, require_api_key: true, provider_label: "OpenAI")
        @model_name = model_name.presence
        @api_key = api_key.presence
        @endpoint = endpoint.presence
        @require_api_key = require_api_key
        @provider_label = provider_label
      end

      def generate(run_type:, context:, instructions:)
        raise Ai::Provider::Error, "#{@provider_label} API key is not configured" if @require_api_key && api_key.blank?
        raise Ai::Provider::Error, "#{@provider_label} endpoint is not configured" if !@require_api_key && @endpoint.blank?
        raise Ai::Provider::Error, "AI model name is required for #{@provider_label}" if @model_name.blank?

        http = Net::HTTP.new(endpoint.host, endpoint.port)
        http.use_ssl = endpoint.scheme == "https"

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
        raise Ai::Provider::Error, "#{@provider_label} returned invalid JSON: #{error.message}"
      rescue SocketError, Errno::ECONNREFUSED, Errno::EHOSTUNREACH, Net::OpenTimeout, Net::ReadTimeout, OpenSSL::SSL::SSLError => error
        raise Ai::Provider::Error, "#{@provider_label} request failed: #{error.message}"
      end

      private

      def api_key
        @api_key
      end

      def endpoint
        @parsed_endpoint ||= begin
          raw_endpoint = @endpoint.presence || ENDPOINT.to_s
          uri = URI.parse(raw_endpoint)
          normalized_endpoint(uri)
        rescue URI::InvalidURIError
          raise Ai::Provider::Error, "#{@provider_label} endpoint is invalid"
        end
      end

      def request_headers
        headers = { "Content-Type" => "application/json" }
        headers["Authorization"] = "Bearer #{api_key}" if api_key.present?
        headers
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

      def normalized_endpoint(uri)
        trimmed_path = uri.path.to_s.sub(%r{/*$}, "")
        path = if trimmed_path.blank?
          "/v1/chat/completions"
        elsif trimmed_path.end_with?("/chat/completions")
          trimmed_path
        else
          "#{trimmed_path}/chat/completions"
        end

        uri.path = path
        uri
      end
    end
  end
end
