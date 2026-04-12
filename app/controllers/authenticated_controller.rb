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
    cases: %w[case_opened],
    ai_assist: %w[ai_signal_detected ai_task_created ai_suggestion_approved ai_digest_completed]
  }.freeze
  TASK_PERMISSION_BY_SUBJECT = {
    "Customer" => :customers,
    "Job" => :jobs,
    "Appointment" => :appointments,
    "Invoice" => :invoices,
    "RecoverySequence" => :recovery,
    "CaseRecord" => :cases,
    "Testimonial" => :testimonials,
    "TestimonialRequest" => :testimonials,
    "PolicyTemplate" => :policies,
    "PolicyAcknowledgment" => :policies,
    "ActionLink" => :policies,
    "Integration" => :integrations,
    "WebhookDelivery" => :integrations
  }.freeze

  before_action :authenticate_user!
  before_action :set_current_authenticated_session!
  before_action :set_current_membership!
  before_action :enforce_session_timeout!
  before_action :set_current_workspace!

  helper_method :workspace_permission?, :privileged_access?, :task_visible?, :tasks_access?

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

  def tasks_access?
    return true if workspace_permission?(:all)

    TASK_PERMISSION_BY_SUBJECT.values.uniq.any? { |permission| workspace_permission?(permission) } || workspace_permission?(:ai_assist)
  end

  def visible_workspace_tasks
    @visible_workspace_tasks ||= current_workspace.tasks
      .includes(:assignee, :created_by, :case_record, :ai_suggestion)
      .recent_first
      .select { |task| task_visible?(task) }
  end

  def task_visible?(task)
    return false unless tasks_access?
    return workspace_permission?(:cases) if task.case_record.present? || task.case_id.present?
    return workspace_permission?(:ai_assist) || privileged_access? if task.subject.blank?

    permission = TASK_PERMISSION_BY_SUBJECT[task.subject_type]
    permission.present? ? workspace_permission?(permission) : workspace_permission?(:ai_assist)
  end

  def enforce_session_timeout!
    last_seen_at = current_user_session&.last_seen_at
    timeout_window = privileged_session? ? 30.minutes : 8.hours

    if last_seen_at.present? && last_seen_at < timeout_window.ago
      current_user_session&.sign_out!
      SecurityAuditor.log_for_user_workspaces(
        user: current_user,
        auditable: current_user_session || current_user,
        action: "logout",
        changes: { signed_out_at: current_user_session&.signed_out_at, reason: "timeout" },
        actor: current_user
      )
      sign_out(:user)
      reset_session
      redirect_to new_user_session_path, alert: "Your session expired. Sign in again to keep Dossier secure."
      return
    end

    current_user_session&.touch_activity!
    current_membership&.update_column(:last_active_at, Time.current)
  end

  def privileged_session?
    privileged_access?
  end

  def privileged_access?
    current_user.platform_admin? || current_membership.role&.key == "owner"
  end

  def require_privileged_access!
    return if privileged_access?

    redirect_to dashboard_path, alert: "That area is limited to privileged platform and workspace owners."
  end

  def set_current_authenticated_session!
    if session[:user_session_token].blank?
      raw_token, user_session = UserSession.issue_for(
        user: current_user,
        ip_address: request.remote_ip,
        user_agent: request.user_agent,
        mfa_verified_at: current_user.requires_mfa? ? Time.current : nil
      )
      session[:user_session_token] = raw_token
      Current.user_session = user_session
      return
    end

    user_session = UserSession.lookup(current_user, session[:user_session_token])

    if user_session.blank? || !user_session.active?
      sign_out(:user)
      reset_session
      redirect_to new_user_session_path, alert: "Your session is no longer active. Sign in again to continue."
      return
    end

    Current.user_session = user_session
  end
end
