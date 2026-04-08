module Settings
  class SecurityController < AuthenticatedController
    before_action :require_privileged_access!

    def show
      @user_sessions = current_user.user_sessions.recent_first
      @security_audits = current_workspace.audit_entries
        .where(action: %w[login logout membership_role_changed mfa_enrolled session_revoked])
        .order(created_at: :desc)
        .limit(20)
    end
  end
end
