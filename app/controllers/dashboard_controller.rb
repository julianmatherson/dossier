class DashboardController < AuthenticatedController
  def show
    @workspace = current_workspace
    @recent_events = visible_workspace_events.recent_first.limit(8)
    @customer_count = workspace_permission?(:customers) ? @workspace.customers.count : 0
    @open_job_count = workspace_permission?(:jobs) ? @workspace.jobs.where(status: %w[draft scheduled in_progress]).count : 0
    @active_team_count = @workspace.memberships.active.count
    @upcoming_appointment_count = workspace_permission?(:appointments) ? @workspace.appointments.where("starts_at >= ?", Time.current).count : 0
    @upcoming_appointments = if workspace_permission?(:appointments)
      @workspace.appointments.where("starts_at >= ?", Time.current).order(:starts_at).limit(5)
    else
      Appointment.none
    end
    @approved_testimonial_count = workspace_permission?(:testimonials) ? @workspace.testimonials.permission_approved.count : nil
    @open_testimonial_request_count = workspace_permission?(:testimonials) ? @workspace.testimonial_requests.where(status: %w[pending sent]).count : nil
    @collected_revenue_cents = workspace_permission?(:invoices) ? @workspace.payments.succeeded.sum(:amount_cents) : nil
    @open_case_count = workspace_permission?(:cases) ? @workspace.case_records.where(status: %w[open in_review]).count : nil
    @acknowledged_policy_count = workspace_permission?(:policies) ? @workspace.policy_acknowledgments.acknowledged.count : nil
    @live_action_link_count = workspace_permission?(:policies) ? @workspace.action_links.where(status: %w[pending viewed]).count : nil
    @at_risk_invoices = if workspace_permission?(:invoices)
      @workspace.invoices.where(status: %w[overdue uncollectible]).order(due_on: :asc).limit(5)
    else
      Invoice.none
    end
    @active_sequences = if workspace_permission?(:recovery)
      @workspace.recovery_sequences.where(status: %w[active paused]).order(updated_at: :desc).limit(5)
    else
      RecoverySequence.none
    end
    @open_tasks = visible_workspace_tasks.reject(&:completed?).first(6)
  end
end
