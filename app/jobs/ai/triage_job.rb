module Ai
  class TriageJob < ApplicationJob
    queue_as :default

    def perform(workspace_id:, actor_id: nil, trigger_mode: "manual", source_type: nil, source_id: nil)
      workspace = Workspace.find(workspace_id)
      actor = actor_id.present? ? User.find_by(id: actor_id) : nil
      source = Ai::SourceResolver.call(workspace: workspace, source_type: source_type, source_id: source_id)

      Ai::TriageRunner.call(
        workspace: workspace,
        actor: actor,
        trigger_mode: trigger_mode,
        source: source
      )
    end
  end
end
