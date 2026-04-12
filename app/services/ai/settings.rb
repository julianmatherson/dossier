module Ai
  module Settings
    PROVIDER_KEYS = %w[openai local_openai fake].freeze
    REDACTION_MODES = %w[redacted full_context metadata_only].freeze
    EVENT_AUTHORITY_MODES = %w[signal_only draft_events auto_operational].freeze
    DETECTOR_AUTOMATION_MODES = %w[off suggest auto_task].freeze

    DETECTOR_DEFAULTS = {
      "invoice_without_recovery" => { "enabled" => true, "automation" => "auto_task" },
      "appointment_needs_follow_up" => { "enabled" => true, "automation" => "auto_task" },
      "no_show_without_case" => { "enabled" => true, "automation" => "suggest" },
      "stale_job_follow_up" => { "enabled" => true, "automation" => "auto_task" },
      "completed_job_needs_testimonial" => { "enabled" => true, "automation" => "suggest" },
      "case_missing_evidence_tasks" => { "enabled" => true, "automation" => "auto_task" },
      "action_link_attention" => { "enabled" => true, "automation" => "auto_task" },
      "integration_delivery_failure" => { "enabled" => true, "automation" => "auto_task" }
    }.freeze

    DEFAULTS = {
      "enabled" => false,
      "provider_key" => "openai",
      "model_name" => "",
      "prompt_version" => "triage-v1",
      "redaction_mode" => "redacted",
      "auto_create_task_threshold" => 0.85,
      "event_authority_mode" => "signal_only",
      "event_whitelist" => [],
      "detectors" => DETECTOR_DEFAULTS
    }.freeze

    module_function

    def load_for(workspace)
      raw = workspace.settings.to_h.deep_stringify_keys.fetch("ai", {})
      deep_merge(DEFAULTS, raw)
    end

    def update(workspace, attributes)
      merged = deep_merge(load_for(workspace), stringify(attributes))
      workspace.settings = workspace.settings.to_h.deep_stringify_keys.merge("ai" => merged)
    end

    def enabled?(workspace)
      load_for(workspace).fetch("enabled", false)
    end

    def available_provider_keys
      return PROVIDER_KEYS unless Rails.env.production?

      PROVIDER_KEYS - [ "fake" ]
    end

    def provider_label(provider_key)
      case provider_key.to_s
      when "openai"
        "OpenAI (your API key)"
      when "local_openai"
        "Local AI (OpenAI-compatible)"
      when "fake"
        "Fake provider (development/test)"
      else
        provider_key.to_s.humanize
      end
    end

    def detector_settings(workspace, detector_key)
      load_for(workspace).fetch("detectors", {}).fetch(detector_key.to_s, {})
    end

    def detector_enabled?(workspace, detector_key)
      detector_settings(workspace, detector_key).fetch("enabled", false)
    end

    def detector_automation_for(workspace, detector_key)
      detector_settings(workspace, detector_key).fetch("automation", "suggest")
    end

    def auto_task_threshold(workspace)
      load_for(workspace).fetch("auto_create_task_threshold", 0.85).to_f
    end

    def event_authority_mode(workspace)
      load_for(workspace).fetch("event_authority_mode", "signal_only")
    end

    def event_whitelist(workspace)
      Array(load_for(workspace).fetch("event_whitelist", [])).map(&:to_s)
    end

    def stringify(value)
      case value
      when Hash
        value.each_with_object({}) do |(key, nested_value), normalized|
          normalized[key.to_s] = stringify(nested_value)
        end
      when Array
        value.map { |item| stringify(item) }
      else
        value
      end
    end

    def deep_merge(left, right)
      left.merge(right) do |_key, old_value, new_value|
        if old_value.is_a?(Hash) && new_value.is_a?(Hash)
          deep_merge(old_value, new_value)
        else
          new_value
        end
      end
    end
  end
end
