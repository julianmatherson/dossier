module Ai
  module Providers
    class Fake
      def initialize(model_name: nil)
        @model_name = model_name.presence || "dossier-fake-v1"
      end

      def generate(run_type:, context:, instructions:)
        case run_type.to_s
        when "digest"
          digest_response(context, instructions)
        when "case_assist"
          case_assist_response(context)
        else
          { "suggestions" => [] }
        end
      end

      private

      def digest_response(context, instructions)
        source = context["source"].to_h
        digest_inputs = Array(context["digest_inputs"])
        detected_entities = detect_entities(digest_inputs.join(" "))

        {
          "suggestions" => [
            {
              "suggestion_type" => "digest",
              "title" => "Review imported #{source["type"].to_s.humanize.presence || "digest"}",
              "summary" => "Captured structured candidates from #{source["label"].presence || "the selected source"} for operator review.",
              "confidence" => detected_entities.any? ? 0.78 : 0.58,
              "payload" => {
                "instructions" => instructions.to_s.truncate(160),
                "detected_entities" => detected_entities,
                "source_type" => source["type"],
                "source_label" => source["label"],
                "input_count" => digest_inputs.size
              }
            }
          ]
        }
      end

      def case_assist_response(context)
        source = context["source"].to_h

        {
          "suggestions" => [
            {
              "suggestion_type" => "task",
              "title" => "Review #{source["label"].presence || "case"} follow-up",
              "summary" => "Fake provider drafted a follow-up task from the available case context.",
              "confidence" => 0.66,
              "payload" => {
                "title" => "Review #{source["label"].presence || "case"} follow-up",
                "description" => "Use the timeline, evidence requirements, and open records to decide the next operator action.",
                "priority" => "normal"
              }
            }
          ]
        }
      end

      def detect_entities(text)
        value = text.to_s.downcase
        entities = []
        entities << "invoice" if value.include?("invoice")
        entities << "appointment" if value.include?("appointment")
        entities << "policy" if value.include?("policy")
        entities << "customer" if value.include?("customer")
        entities << "task" if value.include?("task")
        entities
      end
    end
  end
end
