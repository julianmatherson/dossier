module Settings
  class AiController < AuthenticatedController
    require_workspace_permission :ai_assist

    before_action :require_privileged_access!
    before_action :set_ai_settings

    def edit
    end

    def update
      settings_attributes = normalized_ai_settings_params
      Ai::Settings.update(current_workspace, settings_attributes)
      apply_provider_credential_params(settings_attributes)
      validate_settings(settings_attributes)

      if @ai_errors.blank? && current_workspace.valid? && @ai_provider_credential.valid?
        ActiveRecord::Base.transaction do
          current_workspace.save!
          @ai_provider_credential.save!
        end

        record_audit!(auditable: current_workspace, action: "ai_settings_updated", changes: audit_snapshot)
        redirect_to edit_workspace_settings_ai_path(workspace_slug: current_workspace.slug), notice: "AI settings saved."
      else
        @ai_settings = current_workspace.ai_settings
        collect_ai_errors
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_ai_settings
      @ai_settings = current_workspace.ai_settings
      @ai_provider_credential = current_workspace.ai_provider_credential || current_workspace.build_ai_provider_credential
      @detector_defaults = Ai::Settings::DETECTOR_DEFAULTS
      @provider_options = Ai::Settings.available_provider_keys.map { |key| [ Ai::Settings.provider_label(key), key ] }
      @event_whitelist_options = Ai::SuggestionApplier::AUTO_OPERATIONAL_EVENT_TYPES
      @ai_errors = []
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

      raw["provider_key"] = raw["provider_key"].presence || @ai_settings["provider_key"]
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

    def normalized_provider_credential_params
      params.fetch(:ai_provider_credential, ActionController::Parameters.new).permit(:api_key, :clear_api_key, :local_endpoint).to_h
    end

    def apply_provider_credential_params(settings_attributes)
      credential_params = normalized_provider_credential_params
      @ai_provider_credential.required_enabled = settings_attributes["enabled"]
      @ai_provider_credential.required_provider_key = settings_attributes["provider_key"]
      @ai_provider_credential.clear_api_key = credential_params["clear_api_key"]
      @ai_provider_credential.local_endpoint = credential_params["local_endpoint"]
      @ai_provider_credential.api_key = credential_params["api_key"] if credential_params["api_key"].present?
    end

    def validate_settings(settings_attributes)
      @ai_errors = []

      unless Ai::Settings.available_provider_keys.include?(settings_attributes["provider_key"])
        @ai_errors << "Select a supported AI provider."
      end

      return unless settings_attributes["enabled"]
      return if settings_attributes["provider_key"] == "fake"

      @ai_errors << "Model name is required when AI assist is enabled." if settings_attributes["model_name"].blank?
    end

    def collect_ai_errors
      @ai_errors = (@ai_errors + current_workspace.errors.full_messages + @ai_provider_credential.errors.full_messages).uniq
    end

    def audit_snapshot
      settings_change = current_workspace.saved_changes.fetch("settings", {})
      settings_snapshot = if settings_change.is_a?(Array)
        { "before" => settings_change.first, "after" => settings_change.last }
      else
        settings_change
      end

      settings_snapshot.merge(
        "ai_provider" => {
          "provider_key" => current_workspace.ai_settings["provider_key"],
          "api_key_configured" => @ai_provider_credential.api_key_configured?,
          "api_key_last4" => @ai_provider_credential.api_key_last4,
          "local_endpoint_configured" => @ai_provider_credential.local_endpoint_configured?
        }
      )
    end
  end
end
