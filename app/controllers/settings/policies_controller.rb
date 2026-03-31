module Settings
  class PoliciesController < AuthenticatedController
    def index
      @policy_templates = current_workspace.policy_templates.order(active: :desc, updated_at: :desc)
    end
  end
end
