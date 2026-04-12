module Ai
  class SuggestionsController < AuthenticatedController
    require_workspace_permission :ai_assist

    before_action :set_suggestion

    def approve
      Ai::SuggestionApplier.call(suggestion: @suggestion, reviewer: current_user)
      redirect_back fallback_location: workspace_ai_triage_path(workspace_slug: current_workspace.slug), notice: "Suggestion applied."
    rescue StandardError => error
      redirect_back fallback_location: workspace_ai_triage_path(workspace_slug: current_workspace.slug), alert: error.message
    end

    def dismiss
      if @suggestion.update(status: "dismissed", reviewer: current_user, reviewed_at: Time.current)
        record_audit!(auditable: @suggestion, action: "ai_suggestion_dismissed", changes: { status: "dismissed" })
        redirect_back fallback_location: workspace_ai_triage_path(workspace_slug: current_workspace.slug), notice: "Suggestion dismissed."
      else
        redirect_back fallback_location: workspace_ai_triage_path(workspace_slug: current_workspace.slug), alert: @suggestion.errors.full_messages.to_sentence
      end
    end

    private

    def set_suggestion
      @suggestion = current_workspace.ai_suggestions.find(params[:id])
    end
  end
end
