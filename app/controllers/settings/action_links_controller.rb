module Settings
  class ActionLinksController < AuthenticatedController
    require_workspace_permission :policies

    before_action :set_action_link, only: [ :revoke, :resend, :rotate ]

    def index
      @action_links = current_workspace.action_links
        .includes(:revoked_by, :subject)
        .recent_first

      @inventory_counts = {
        active: @action_links.count { |action_link| action_link.inventory_state == "active" },
        expired: @action_links.count { |action_link| action_link.inventory_state == "expired" },
        viewed: @action_links.count { |action_link| action_link.inventory_state == "viewed" },
        revoked: @action_links.count { |action_link| action_link.inventory_state == "revoked" }
      }
    end

    def revoke
      if @action_link.completed?
        redirect_to redirect_target, alert: "Completed links cannot be revoked."
        return
      end

      @action_link.revoke!(actor: current_user)
      record_audit!(auditable: @action_link, action: "action_link_revoked", changes: @action_link.saved_changes)
      redirect_to redirect_target, notice: "Action link revoked."
    end

    def resend
      if @action_link.past_expiry? || @action_link.expired? || @action_link.revoked?
        redirect_to redirect_target, alert: "Expired or revoked links must be rotated before they can be resent."
        return
      end

      @action_link.resend!
      record_audit!(auditable: @action_link, action: "action_link_resent", changes: @action_link.saved_changes)
      redirect_to redirect_target, notice: "Action link refreshed for resend: #{action_link_url(@action_link.token)}"
    end

    def rotate
      fresh_token = @action_link.rotate!
      record_audit!(auditable: @action_link, action: "action_link_rotated", changes: @action_link.saved_changes)
      redirect_to redirect_target, notice: "Fresh action link issued: #{action_link_url(fresh_token)}"
    end

    private

    def set_action_link
      @action_link = current_workspace.action_links.find(params[:id])
    end

    def redirect_target
      params[:return_to].presence || workspace_settings_action_links_path(workspace_slug: current_workspace.slug)
    end
  end
end
