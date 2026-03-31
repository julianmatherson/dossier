class AppointmentsController < AuthenticatedController
  def index
    @appointments = current_workspace.appointments.includes(:customer, :job).order(:starts_at)
  end

  def new
    @appointment = current_workspace.appointments.new(status: "scheduled", starts_at: 1.day.from_now.change(hour: 9, min: 0))
  end

  def create
    @appointment = current_workspace.appointments.new(appointment_params.merge(assigned_user: current_user))

    if @appointment.save
      AuditEntry.create!(workspace: current_workspace, user: current_user, auditable: @appointment, action: "appointment_created", changes_jsonb: @appointment.attributes)
      EventWriter.call(
        workspace: current_workspace,
        event_type: @appointment.confirmed? ? "appointment_confirmed" : "reminder_sent",
        actor: current_user,
        subject: @appointment,
        payload: { summary: "#{@appointment.customer.display_name} appointment scheduled for #{I18n.l(@appointment.starts_at, format: :long)}." }
      )
      redirect_to workspace_appointments_path(workspace_slug: current_workspace.slug), notice: "Appointment created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  private

  def appointment_params
    params.require(:appointment).permit(:customer_id, :job_id, :starts_at, :ends_at, :location, :status, :notes)
  end
end
