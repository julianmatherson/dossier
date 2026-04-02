class AuthenticatedController < ApplicationController
  EVENT_TYPES_BY_PERMISSION = {
    customers: %w[inquiry_received],
    jobs: %w[
      quote_sent
      terms_acknowledged
      deposit_requested
      deposit_paid
      file_uploaded
      service_started
      service_completed
    ],
    appointments: %w[appointment_confirmed reminder_sent],
    invoices: %w[invoice_generated payment_failed invoice_overdue],
    recovery: %w[recovery_sequence_started recovery_sequence_stopped],
    testimonials: %w[testimonial_requested testimonial_received],
    cases: %w[case_opened]
  }.freeze

  before_action :authenticate_user!
  before_action :set_current_membership!
  before_action :set_current_workspace!

  helper_method :workspace_permission?

  def self.require_workspace_permission(permission, **options)
    before_action(**options) { require_workspace_permission!(permission) }
  end

  private

  def record_audit!(auditable:, action:, changes:)
    AuditEntry.create!(
      workspace: current_workspace,
      user: current_user,
      auditable: auditable,
      action: action,
      changes_jsonb: changes
    )
  end

  def set_current_membership!
    membership = active_memberships.find_by(id: session[:membership_id]) if session[:membership_id].present?
    membership ||= active_memberships.order(:created_at).first

    if membership.present?
      Current.user = current_user
      Current.membership = membership
      session[:membership_id] = membership.id
      return
    end

    session.delete(:membership_id)
    redirect_to root_path, alert: "Your account is not assigned to an active workspace."
  end

  def set_current_workspace!
    membership = if params[:workspace_slug].present?
      active_memberships.joins(:workspace).find_by!(workspaces: { slug: params[:workspace_slug] })
    else
      current_membership
    end

    Current.user = current_user
    Current.workspace = membership.workspace
    Current.membership = membership
    session[:membership_id] = membership.id
  end

  def active_memberships
    current_user.memberships.active.includes(:workspace, :role)
  end

  def workspace_permissions
    @workspace_permissions ||= current_membership.role&.permissions_jsonb.to_h.stringify_keys
  end

  def workspace_permission?(permission)
    workspace_permissions["all"] == true || workspace_permissions[permission.to_s] == true
  end

  def require_workspace_permission!(permission)
    return if workspace_permission?(permission)

    redirect_to dashboard_path, alert: "Your role does not have access to that area."
  end

  def visible_workspace_events
    current_workspace.events.where(event_type: visible_workspace_event_types)
  end

  def visible_workspace_event_types
    return EventTaxonomy::CORE if workspace_permission?(:all)

    EVENT_TYPES_BY_PERMISSION.each_with_object([]) do |(permission, event_types), visible_event_types|
      visible_event_types.concat(event_types) if workspace_permission?(permission)
    end.uniq
  end
end
