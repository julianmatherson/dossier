module Ai
  class DigestRunner
    def self.call(...)
      new(...).call
    end

    def initialize(workspace:, actor: nil, source: nil, input_text: nil, trigger_mode: "manual")
      @workspace = workspace
      @actor = actor
      @source = source
      @input_text = input_text.to_s
      @trigger_mode = trigger_mode
    end

    def call
      raise Ai::Provider::Error, "AI assist is disabled for this workspace" unless Ai::Settings.enabled?(@workspace)

      context = Ai::ContextBuilder.call(
        workspace: @workspace,
        source: @source,
        redaction_mode: @workspace.ai_settings["redaction_mode"],
        digest_inputs: [ @input_text ]
      )

      run = @workspace.ai_runs.create!(
        actor: @actor,
        source: @source,
        trigger_mode: @trigger_mode,
        run_type: "digest",
        status: "running",
        provider_key: @workspace.ai_settings["provider_key"],
        provider_model: @workspace.ai_settings["model_name"],
        prompt_version: "digest-v1",
        redaction_policy: normalize_redaction_policy,
        input_fingerprint: Digest::SHA256.hexdigest(context.to_json),
        output_jsonb: {},
        usage_jsonb: {},
        metadata_jsonb: { source_type: @source&.class&.name },
        started_at: Time.current
      )

      response = Ai::Provider.generate(
        workspace: @workspace,
        run_type: "digest",
        context: context,
        instructions: "Extract structured operational candidates. Do not create customer-facing actions."
      )

      suggestions = response.fetch("suggestions").map do |payload|
        normalized_payload = payload.deep_stringify_keys
        dedupe_key = "digest:#{@source&.class&.name || "text"}:#{@source&.id || Digest::SHA256.hexdigest(@input_text)}:#{normalized_payload.fetch("title").parameterize}"
        existing = @workspace.ai_suggestions.where(dedupe_key: dedupe_key, status: %w[pending applied]).order(created_at: :desc).first
        next existing if existing.present?

        @workspace.ai_suggestions.create!(
          ai_run: run,
          subject: @source,
          suggestion_type: normalized_payload.fetch("suggestion_type", "digest"),
          confidence: normalized_payload.fetch("confidence", 0.5),
          title: normalized_payload.fetch("title"),
          summary: normalized_payload["summary"],
          proposed_payload_jsonb: normalized_payload.fetch("payload", {}),
          dedupe_key: dedupe_key
        )
      end

      run.update!(
        status: "completed",
        completed_at: Time.current,
        output_jsonb: { created_suggestion_ids: suggestions.map(&:id), suggestion_count: suggestions.size }
      )

      EventWriter.call(
        workspace: @workspace,
        event_type: "ai_digest_completed",
        actor: @actor,
        subject: @source,
        channel: "ai",
        payload: {
          summary: "AI digest completed for #{@source&.class&.name&.humanize || "text input"}.",
          suggestion_count: suggestions.size
        },
        metadata: { ai_run_id: run.id }
      )

      run
    rescue StandardError => error
      run&.update!(status: "failed", completed_at: Time.current, error_message: error.message)
      raise
    end

    private

    def normalize_redaction_policy
      case @workspace.ai_settings["redaction_mode"]
      when "full_context"
        "full_context"
      when "metadata_only"
        "metadata_only"
      else
        "redacted"
      end
    end
  end
end
