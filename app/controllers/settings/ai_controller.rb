module Settings
  class AiController < AuthenticatedController
    require_workspace_permission :ai_assist

    before_action :require_privileged_access!
    before_action :set_ai_settings

    def edit
    end

    def update
      Ai::Settings.update(current_workspace, normalized_ai_settings_params)

      if current_workspace.save
        record_audit!(auditable: current_workspace, action: "ai_settings_updated", changes: current_workspace.saved_changes.fetch("settings", {}))
        redirect_to edit_workspace_settings_ai_path(workspace_slug: current_workspace.slug), notice: "AI settings saved."
      else
        @ai_settings = current_workspace.ai_settings
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_ai_settings
      @ai_settings = current_workspace.ai_settings
      @detector_defaults = Ai::Settings::DETECTOR_DEFAULTS
      @event_whitelist_options = Ai::SuggestionApplier::AUTO_OPERATIONAL_EVENT_TYPES
    end

    def normalized_ai_settings_params
      raw = params.require(:ai_settings).permit(
        :enabled,
        :provider_key,
        :model_name,
        :prompt_version,
        :redaction_mode,
        :auto_create_task_threshold,
        :event_authority_mode,
        event_whitelist: [],
        detectors: {}
      ).to_h

      raw["enabled"] = ActiveModel::Type::Boolean.new.cast(raw["enabled"])
      raw["auto_create_task_threshold"] = raw["auto_create_task_threshold"].to_f
      raw["event_whitelist"] = Array(raw["event_whitelist"]).reject(&:blank?)
      raw["detectors"] = normalize_detectors(raw["detectors"])
      raw
    end

    def normalize_detectors(detectors)
      detectors.to_h.each_with_object({}) do |(key, value), normalized|
        detector_hash = value.to_h
        normalized[key] = {
          "enabled" => ActiveModel::Type::Boolean.new.cast(detector_hash["enabled"]),
          "automation" => detector_hash["automation"].presence || "suggest"
        }
      end
    end
  end
end
