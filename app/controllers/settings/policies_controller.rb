module Settings
  class PoliciesController < AuthenticatedController
    require_workspace_permission :policies

    before_action :set_policy_template, only: [ :show, :edit, :update, :destroy ]

    def index
      @policy_templates = current_workspace.policy_templates.order(active: :desc, updated_at: :desc)
    end

    def show
    end

    def edit
    end

    def update
      if @policy_template.update(policy_template_params)
        record_audit!(auditable: @policy_template, action: "policy_template_updated", changes: @policy_template.saved_changes) if @policy_template.saved_changes.present?
        redirect_to workspace_settings_policy_path(workspace_slug: current_workspace.slug, id: @policy_template), notice: "Policy updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      snapshot = @policy_template.attributes
      @policy_template.destroy!
      record_audit!(auditable: @policy_template, action: "policy_template_deleted", changes: snapshot)
      redirect_to workspace_settings_policies_path(workspace_slug: current_workspace.slug), notice: "Policy deleted."
    end

    private

    def set_policy_template
      @policy_template = current_workspace.policy_templates.find(params[:id])
    end

    def policy_template_params
      params.require(:policy_template).permit(:name, :category, :version, :active, :body)
    end
  end
end
