class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :current_workspace, :current_membership, :current_user_session

  private

  def current_workspace
    Current.workspace
  end

  def current_membership
    Current.membership
  end

  def current_user_session
    Current.user_session
  end

  def after_sign_in_path_for(_resource)
    dashboard_path
  end

  def issue_authenticated_session!(user, mfa_verified_at: nil)
    sign_in(:user, user)
    raw_token, user_session = UserSession.issue_for(
      user: user,
      ip_address: request.remote_ip,
      user_agent: request.user_agent,
      mfa_verified_at: mfa_verified_at
    )

    session[:user_session_token] = raw_token
    Current.user_session = user_session
    user.reset_privileged_failures!

    SecurityAuditor.log_for_user_workspaces(
      user: user,
      auditable: user_session,
      action: "login",
      changes: {
        signed_in_at: user_session.signed_in_at,
        ip_address: user_session.ip_address,
        mfa_verified_at: user_session.mfa_verified_at
      },
      actor: user
    )

    user_session
  end
end
