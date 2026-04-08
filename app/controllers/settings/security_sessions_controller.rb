module Settings
  class SecuritySessionsController < AuthenticatedController
    before_action :require_privileged_access!

    def destroy
      user_session = current_user.user_sessions.find(params[:id])
      user_session.revoke!(actor: current_user)

      SecurityAuditor.log_for_user_workspaces(
        user: current_user,
        auditable: user_session,
        action: "session_revoked",
        changes: { revoked_at: user_session.revoked_at, session_id: user_session.id },
        actor: current_user
      )

      redirect_to workspace_settings_security_path(workspace_slug: current_workspace.slug), notice: "Session revoked."
    end
  end
end
