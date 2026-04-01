class CustomersController < AuthenticatedController
  require_workspace_permission :customers

  before_action :set_customer, only: [ :show, :edit, :update, :destroy ]

  def index
    @customers = current_workspace.customers.includes(:jobs, :appointments).order(created_at: :desc)
  end

  def show
    @jobs = workspace_permission?(:jobs) ? @customer.jobs.order(created_at: :desc) : Job.none
    @appointments = workspace_permission?(:appointments) ? @customer.appointments.order(starts_at: :desc) : Appointment.none
    @invoices = workspace_permission?(:invoices) ? @customer.invoices.order(created_at: :desc) : Invoice.none
    @events = visible_workspace_events.where(subject: @customer).recent_first.limit(12)
  end

  def edit
  end

  def new
    @customer = current_workspace.customers.new(status: "active")
  end

  def create
    @customer = current_workspace.customers.new(customer_params.merge(created_by: current_user))

    if @customer.save
      record_audit!(auditable: @customer, action: "customer_created", changes: @customer.attributes)
      EventWriter.call(
        workspace: current_workspace,
        event_type: "inquiry_received",
        actor: current_user,
        subject: @customer,
        payload: { summary: "#{@customer.display_name} was added to the workspace." }
      )
      redirect_to workspace_customer_path(workspace_slug: current_workspace.slug, id: @customer.id), notice: "Customer created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def update
    if @customer.update(customer_params)
      record_audit!(auditable: @customer, action: "customer_updated", changes: @customer.saved_changes) if @customer.saved_changes.present?
      redirect_to workspace_customer_path(workspace_slug: current_workspace.slug, id: @customer.id), notice: "Customer updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    snapshot = @customer.attributes
    @customer.destroy!
    record_audit!(auditable: @customer, action: "customer_deleted", changes: snapshot)
    redirect_to workspace_customers_path(workspace_slug: current_workspace.slug), notice: "Customer deleted."
  end

  private

  def set_customer
    @customer = current_workspace.customers.find(params[:id])
  end

  def customer_params
    params.require(:customer).permit(:name, :company_name, :email, :phone, :status, :time_zone, :notes)
  end
end
