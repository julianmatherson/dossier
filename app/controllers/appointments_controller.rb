class AppointmentsController < AuthenticatedController
  require_workspace_permission :appointments

  before_action :load_schedule, only: :index
  before_action :set_appointment, only: [ :show, :edit, :update, :destroy ]

  def index
  end

  def show
  end

  def edit
  end

  def new
    starts_at = parsed_starts_at || 1.day.from_now.change(hour: 9, min: 0)
    @appointment = current_workspace.appointments.new(
      status: "scheduled",
      starts_at: starts_at,
      ends_at: starts_at + 1.hour
    )
  end

  def create
    @appointment = current_workspace.appointments.new(appointment_params.merge(assigned_user: current_user))

    if @appointment.save
      record_audit!(auditable: @appointment, action: "appointment_created", changes: @appointment.attributes)
      EventWriter.call(
        workspace: current_workspace,
        event_type: @appointment.confirmed? ? "appointment_confirmed" : "reminder_sent",
        actor: current_user,
        subject: @appointment,
        payload: { summary: "#{@appointment.customer.display_name} appointment scheduled for #{I18n.l(@appointment.starts_at, format: :long)}." }
      )

      respond_to do |format|
        format.html do
          redirect_to workspace_appointments_path(workspace_slug: current_workspace.slug), notice: "Appointment created."
        end

        format.turbo_stream do
          load_schedule
          flash.now[:notice] = "Appointment created."
        end
      end
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @appointment.update(appointment_params)
      record_audit!(auditable: @appointment, action: "appointment_updated", changes: @appointment.saved_changes) if @appointment.saved_changes.present?
      redirect_to workspace_appointment_path(workspace_slug: current_workspace.slug, id: @appointment), notice: "Appointment updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    snapshot = @appointment.attributes
    @appointment.destroy!
    record_audit!(auditable: @appointment, action: "appointment_deleted", changes: snapshot)
    redirect_to workspace_appointments_path(workspace_slug: current_workspace.slug), notice: "Appointment deleted."
  end

  private

  def load_schedule
    @appointments = current_workspace.appointments.includes(:customer, :job, :assigned_user).order(:starts_at).to_a

    reference_date = @appointments.find { |appointment| appointment.starts_at >= Time.current }&.starts_at&.in_time_zone&.to_date ||
      @appointments.last&.starts_at&.in_time_zone&.to_date ||
      Time.zone.today

    @calendar_start = reference_date.beginning_of_week
    @calendar_end = @calendar_start + 41.days
    @calendar_days = (@calendar_start..@calendar_end).to_a
    @appointments_by_day = @appointments
      .select { |appointment| @calendar_days.include?(appointment.starts_at.in_time_zone.to_date) }
      .group_by { |appointment| appointment.starts_at.in_time_zone.to_date }
    @upcoming_appointments = @appointments.select { |appointment| appointment.starts_at >= Time.current }.first(6)
    @recent_appointments = @appointments.select { |appointment| appointment.starts_at < Time.current }.last(4).reverse
  end

  def set_appointment
    @appointment = current_workspace.appointments.includes(:customer, :job, :assigned_user).find(params[:id])
  end

  def parsed_starts_at
    return if params[:starts_at].blank?

    Time.zone.parse(params[:starts_at])
  rescue ArgumentError
    nil
  end

  def appointment_params
    params.require(:appointment).permit(:customer_id, :job_id, :starts_at, :ends_at, :location, :status, :notes)
  end
end
