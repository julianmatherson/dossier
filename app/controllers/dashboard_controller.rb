class DashboardController < AuthenticatedController
  def show
    @workspace = current_workspace
    @recent_events = visible_workspace_events.recent_first.limit(8)
    @customer_count = workspace_permission?(:customers) ? @workspace.customers.count : 0
    @open_job_count = workspace_permission?(:jobs) ? @workspace.jobs.where(status: %w[draft scheduled in_progress]).count : 0
    @upcoming_appointment_count = workspace_permission?(:appointments) ? @workspace.appointments.where("starts_at >= ?", Time.current).count : 0
    @upcoming_appointments = if workspace_permission?(:appointments)
      @workspace.appointments.where("starts_at >= ?", Time.current).order(:starts_at).limit(5)
    else
      Appointment.none
    end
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
  end
end
