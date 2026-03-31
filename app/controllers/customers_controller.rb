class CustomersController < AuthenticatedController
  before_action :set_customer, only: :show

  def index
    @customers = current_workspace.customers.includes(:jobs, :appointments).order(created_at: :desc)
  end

  def show
    @jobs = @customer.jobs.order(created_at: :desc)
    @appointments = @customer.appointments.order(starts_at: :desc)
    @invoices = @customer.invoices.order(created_at: :desc)
    @events = current_workspace.events.where(subject: @customer).recent_first.limit(12)
  end

  def new
    @customer = current_workspace.customers.new(status: "active")
  end

  def create
    @customer = current_workspace.customers.new(customer_params.merge(created_by: current_user))

    if @customer.save
      AuditEntry.create!(workspace: current_workspace, user: current_user, auditable: @customer, action: "customer_created", changes_jsonb: @customer.attributes)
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

  private

  def set_customer
    @customer = current_workspace.customers.find(params[:id])
  end

  def customer_params
    params.require(:customer).permit(:name, :company_name, :email, :phone, :status, :time_zone, :notes)
  end
end
