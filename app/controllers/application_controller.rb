class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  helper_method :current_workspace, :current_membership

  private

  def current_workspace
    Current.workspace
  end

  def current_membership
    Current.membership
  end

  def after_sign_in_path_for(_resource)
    dashboard_path
  end
end
