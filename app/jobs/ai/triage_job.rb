module Ai
  class TriageJob < ApplicationJob
    queue_as :default

    def perform(workspace_id:, actor_id: nil, trigger_mode: "manual", source_type: nil, source_id: nil)
      workspace = Workspace.find(workspace_id)
      actor = actor_id.present? ? User.find_by(id: actor_id) : nil
      source = resolve_source(workspace, source_type, source_id)

      Ai::TriageRunner.call(
        workspace: workspace,
        actor: actor,
        trigger_mode: trigger_mode,
        source: source
      )
    end

    private

    def resolve_source(workspace, source_type, source_id)
      return if source_type.blank? || source_id.blank?

      klass = source_type.safe_constantize
      return if klass.blank? || !klass.reflect_on_association(:workspace)

      klass.find_by(id: source_id, workspace_id: workspace.id)
    end
  end
end
