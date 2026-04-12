module Ai
  class TriageController < AuthenticatedController
    require_workspace_permission :ai_assist

    def show
      @pending_suggestions = current_workspace.ai_suggestions.pending.recent_first.limit(20)
      @auto_tasks = visible_workspace_tasks.select { |task| task.source.in?(%w[ai_auto ai_suggested]) }.first(12)
      @recent_runs = current_workspace.ai_runs.includes(:source).order(created_at: :desc).limit(12)
      @digest_source = digest_source
    end

    def run
      unless current_workspace.ai_enabled?
        redirect_to workspace_ai_triage_path(workspace_slug: current_workspace.slug), alert: "Enable AI assist in settings before running triage."
        return
      end

      Ai::TriageJob.perform_later(
        workspace_id: current_workspace.id,
        actor_id: current_user.id,
        trigger_mode: "manual"
      )

      record_audit!(auditable: current_workspace, action: "ai_triage_requested", changes: { trigger_mode: "manual" })
      redirect_to workspace_ai_triage_path(workspace_slug: current_workspace.slug), notice: "AI triage queued."
    end

    def digest
      unless current_workspace.ai_enabled?
        redirect_to workspace_ai_triage_path(workspace_slug: current_workspace.slug), alert: "Enable AI assist in settings before running a digest."
        return
      end

      source = digest_source
      if digest_source_requested? && source.blank?
        redirect_to workspace_ai_triage_path(workspace_slug: current_workspace.slug), alert: "The selected digest context is no longer available."
        return
      end

      input_text = digest_request_params[:input_text].to_s.strip
      if input_text.blank? && source.blank?
        redirect_to workspace_ai_triage_path(workspace_slug: current_workspace.slug), alert: "Paste notes or attach a record before running a digest."
        return
      end

      Ai::DigestJob.perform_later(
        workspace_id: current_workspace.id,
        actor_id: current_user.id,
        input_text: input_text,
        trigger_mode: "manual",
        source_type: source&.class&.name,
        source_id: source&.id
      )

      record_audit!(
        auditable: current_workspace,
        action: "ai_digest_requested",
        changes: {
          trigger_mode: "manual",
          source_type: source&.class&.name,
          source_id: source&.id,
          input_length: input_text.length
        }
      )

      redirect_to workspace_ai_triage_path(workspace_slug: current_workspace.slug), notice: "AI digest queued."
    end

    private

    def digest_source
      @digest_source ||= Ai::SourceResolver.call(
        workspace: current_workspace,
        source_type: digest_source_type,
        source_id: digest_source_id
      )
    end

    def digest_source_requested?
      digest_source_type.present? || digest_source_id.present?
    end

    def digest_source_type
      digest_request_params[:source_type].presence || params[:source_type].presence
    end

    def digest_source_id
      digest_request_params[:source_id].presence || params[:source_id].presence
    end

    def digest_request_params
      params.fetch(:digest_request, ActionController::Parameters.new).permit(:input_text, :source_type, :source_id)
    end
  end
end
