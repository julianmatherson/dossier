class InvoicesController < AuthenticatedController
  require_workspace_permission :invoices

  before_action :set_invoice, only: [ :show, :edit, :update, :destroy ]

  def index
    @invoices = current_workspace.invoices.includes(:customer, :job, :payments).order(created_at: :desc)
  end

  def show
    @payments = @invoice.payments.order(paid_at: :desc, created_at: :desc)
    @payment_attempts = @invoice.payment_attempts.order(attempted_at: :desc, created_at: :desc)
  end

  def edit
  end

  def update
    if @invoice.update(invoice_params)
      record_audit!(auditable: @invoice, action: "invoice_updated", changes: @invoice.saved_changes) if @invoice.saved_changes.present?
      redirect_to workspace_invoice_path(workspace_slug: current_workspace.slug, id: @invoice), notice: "Invoice updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    snapshot = @invoice.attributes
    @invoice.destroy!
    record_audit!(auditable: @invoice, action: "invoice_deleted", changes: snapshot)
    redirect_to workspace_invoices_path(workspace_slug: current_workspace.slug), notice: "Invoice deleted."
  end

  private

  def set_invoice
    @invoice = current_workspace.invoices.includes(:customer, :job, :payments, :payment_attempts).find(params[:id])
  end

  def invoice_params
    params.require(:invoice).permit(:customer_id, :job_id, :number, :status, :due_on, :total_cents, :balance_cents, :issued_at, :paid_at)
  end
end
