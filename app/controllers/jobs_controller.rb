class JobsController < AuthenticatedController
  require_workspace_permission :jobs

  before_action :set_job, only: [ :show, :edit, :update, :destroy ]

  def index
    @jobs = current_workspace.jobs.includes(:customer, :appointments).order(created_at: :desc)
  end

  def show
    @appointments = workspace_permission?(:appointments) ? @job.appointments.order(:starts_at) : Appointment.none
    @events = visible_workspace_events.where(subject: @job).recent_first.limit(12)
  end

  def edit
  end

  def new
    @job = current_workspace.jobs.new(status: "draft", currency: "USD")
  end

  def create
    @job = current_workspace.jobs.new(job_params.merge(owner: current_user))

    if @job.save
      record_audit!(auditable: @job, action: "job_created", changes: @job.attributes)
      EventWriter.call(
        workspace: current_workspace,
        event_type: "quote_sent",
        actor: current_user,
        subject: @job,
        payload: { summary: "#{@job.title} opened for #{@job.customer.display_name}." }
      )
      redirect_to workspace_job_path(workspace_slug: current_workspace.slug, id: @job.id), notice: "Job created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @job.update(job_params)
      record_audit!(auditable: @job, action: "job_updated", changes: @job.saved_changes) if @job.saved_changes.present?
      redirect_to workspace_job_path(workspace_slug: current_workspace.slug, id: @job.id), notice: "Job updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    snapshot = @job.attributes
    @job.destroy!
    record_audit!(auditable: @job, action: "job_deleted", changes: snapshot)
    redirect_to workspace_jobs_path(workspace_slug: current_workspace.slug), notice: "Job deleted."
  end

  private

  def set_job
    @job = current_workspace.jobs.find(params[:id])
  end

  def job_params
    params.require(:job).permit(:customer_id, :title, :reference_number, :status, :scope_summary, :starts_on, :ends_on, :currency, :subtotal_cents, :deposit_amount_cents)
  end
end
