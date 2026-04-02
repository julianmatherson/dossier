module Settings
  class InvoiceWorkflowsController < AuthenticatedController
    require_workspace_permission :invoices

    before_action :set_invoice_profile
    before_action :load_policy_templates

    def edit
    end

    def update
      if @invoice_profile.update(invoice_profile_params)
        record_audit!(
          auditable: @invoice_profile,
          action: @invoice_profile.previous_changes.key?("id") ? "invoice_profile_created" : "invoice_profile_updated",
          changes: @invoice_profile.saved_changes
        ) if @invoice_profile.saved_changes.present?

        redirect_to edit_workspace_settings_invoice_workflow_path(workspace_slug: current_workspace.slug), notice: "Invoice workflow saved."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_invoice_profile
      @invoice_profile = current_workspace.invoice_profile || current_workspace.build_invoice_profile
    end

    def load_policy_templates
      @active_policy_templates = current_workspace.policy_templates.order(active: :desc, category: :asc, name: :asc)
    end

    def invoice_profile_params
      params.require(:invoice_profile).permit(
        :company_name,
        :company_email,
        :company_phone,
        :company_address,
        :default_message,
        :default_terms,
        :company_logo,
        :custom_field_labels_text
      )
    end
  end
end
