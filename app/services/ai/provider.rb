module Ai
  class Provider
    class Error < StandardError; end

    RESPONSE_SCHEMA = {
      "type" => "object",
      "required" => [ "suggestions" ],
      "properties" => {
        "suggestions" => {
          "type" => "array",
          "items" => {
            "type" => "object",
            "required" => [ "title" ],
            "properties" => {
              "suggestion_type" => { "type" => "string" },
              "title" => { "type" => "string" },
              "summary" => { "type" => "string" },
              "confidence" => { "type" => "number" },
              "payload" => { "type" => "object" }
            }
          }
        }
      }
    }.freeze

    def self.generate(...)
      new(...).generate
    end

    def initialize(workspace:, run_type:, context:, instructions:)
      @workspace = workspace
      @run_type = run_type
      @context = context
      @instructions = instructions
    end

    def generate
      normalized_response(provider.generate(run_type: @run_type, context: @context, instructions: @instructions))
    end

    private

    def provider
      key = @workspace.ai_settings.fetch("provider_key", "fake")

      case key
      when "openai"
        Ai::Providers::OpenAi.new(model_name: @workspace.ai_settings["model_name"])
      else
        Ai::Providers::Fake.new(model_name: @workspace.ai_settings["model_name"])
      end
    end

    def normalized_response(response)
      unless response.is_a?(Hash)
        raise Error, "AI provider response must be a hash"
      end

      suggestions = Array(response["suggestions"] || response[:suggestions]).map do |suggestion|
        normalized = suggestion.to_h.stringify_keys
        next unless normalized["title"].present?

        {
          "suggestion_type" => normalized["suggestion_type"].presence || "digest",
          "title" => normalized["title"],
          "summary" => normalized["summary"].to_s,
          "confidence" => normalized.fetch("confidence", 0.5).to_f.clamp(0.0, 1.0),
          "payload" => normalized.fetch("payload", {}).to_h
        }
      end.compact

      { "suggestions" => suggestions, "schema" => RESPONSE_SCHEMA }
    end
  end
end
