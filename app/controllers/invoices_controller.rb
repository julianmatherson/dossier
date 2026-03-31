class InvoicesController < AuthenticatedController
  def index
    @invoices = current_workspace.invoices.includes(:customer, :job, :payments).order(created_at: :desc)
  end
end
