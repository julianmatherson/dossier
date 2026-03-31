class AuthenticatedController < ApplicationController
  before_action :authenticate_user!
  before_action :set_current_membership!
  before_action :set_current_workspace!

  private

  def set_current_membership!
    membership = current_user.memberships.includes(:workspace, :role).find_by(id: session[:membership_id])
    membership ||= current_user.memberships.includes(:workspace, :role).order(:created_at).first

    if membership.present?
      Current.membership = membership
      return
    end

    redirect_to root_path, alert: "Your account is not assigned to a workspace yet."
  end

  def set_current_workspace!
    workspace = if params[:workspace_slug].present?
      current_user.workspaces.find_by!(slug: params[:workspace_slug])
    else
      current_membership.workspace
    end

    membership = current_user.memberships.includes(:role).find_by!(workspace: workspace)

    Current.user = current_user
    Current.workspace = workspace
    Current.membership = membership
  end
end
