class DashboardController < AuthenticatedController
  def show
    @workspace = current_workspace
    @recent_events = @workspace.events.recent_first.limit(8)
    @upcoming_appointments = @workspace.appointments.where("starts_at >= ?", Time.current).order(:starts_at).limit(5)
    @at_risk_invoices = @workspace.invoices.where(status: %w[overdue uncollectible]).order(due_on: :asc).limit(5)
    @active_sequences = @workspace.recovery_sequences.where(status: %w[active paused]).order(updated_at: :desc).limit(5)
  end
end
