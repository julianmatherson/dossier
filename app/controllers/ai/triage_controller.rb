module Ai
  class TriageController < AuthenticatedController
    require_workspace_permission :ai_assist

    def show
      @pending_suggestions = current_workspace.ai_suggestions.pending.recent_first.limit(20)
      @auto_tasks = visible_workspace_tasks.select { |task| task.source.in?(%w[ai_auto ai_suggested]) }.first(12)
      @recent_runs = current_workspace.ai_runs.order(created_at: :desc).limit(12)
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
  end
end
