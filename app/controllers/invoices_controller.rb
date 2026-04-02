class InvoicesController < AuthenticatedController
  require_workspace_permission :invoices

  before_action :set_invoice_profile, only: [ :index, :show, :new, :create, :edit, :update ]
  before_action :set_invoice, only: [ :show, :edit, :update, :destroy ]

  def index
    @invoices = current_workspace.invoices.includes(:customer, :job, :payments).order(created_at: :desc)
  end

  def show
    @payments = @invoice.payments.order(paid_at: :desc, created_at: :desc)
    @payment_attempts = @invoice.payment_attempts.order(attempted_at: :desc, created_at: :desc)
  end

  def new
    @invoice = current_workspace.invoices.new(
      status: "draft",
      due_on: 14.days.from_now.to_date,
      customer_id: params[:customer_id].presence,
      job_id: params[:job_id].presence
    )
    prepare_invoice(@invoice, apply_default_message: true)
  end

  def create
    @invoice = current_workspace.invoices.new(invoice_params)
    prepare_invoice(@invoice, apply_default_message: true)
    sync_policy_snapshot(@invoice)

    if @invoice.save
      record_audit!(auditable: @invoice, action: "invoice_created", changes: @invoice.attributes)
      EventWriter.call(
        workspace: current_workspace,
        event_type: "invoice_generated",
        actor: current_user,
        subject: @invoice,
        payload: {
          summary: "#{@invoice.number} generated for #{@invoice.customer.display_name}.",
          amount_cents: @invoice.total_cents,
          due_on: @invoice.due_on&.iso8601,
          attached_policy_count: @invoice.policy_snapshot_jsonb.size,
          custom_field_count: @invoice.custom_fields_jsonb.size
        }
      )
      redirect_to workspace_invoice_path(workspace_slug: current_workspace.slug, id: @invoice), notice: "Invoice generated."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    prepare_invoice(@invoice)
  end

  def update
    @invoice.assign_attributes(invoice_params)
    prepare_invoice(@invoice)
    sync_policy_snapshot(@invoice)

    if @invoice.save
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

  def set_invoice_profile
    @invoice_profile = current_workspace.invoice_profile
  end

  def prepare_invoice(invoice, apply_default_message: false)
    invoice.ensure_custom_fields_from(@invoice_profile)
    return unless apply_default_message
    return unless @invoice_profile&.default_message.present?
    return unless invoice.notes.blank?

    invoice.notes = @invoice_profile.default_message
  end

  def sync_policy_snapshot(invoice)
    should_sync = invoice.new_record? ||
      invoice.attribute_in_database("status") == "draft" ||
      invoice.will_save_change_to_customer_id? ||
      invoice.will_save_change_to_job_id? ||
      invoice.policy_snapshot_jsonb.blank?

    invoice.sync_policy_snapshot! if should_sync
  end

  def invoice_params
    params.require(:invoice).permit(
      :customer_id,
      :job_id,
      :number,
      :summary,
      :status,
      :due_on,
      :total_cents,
      :balance_cents,
      :issued_at,
      :paid_at,
      :notes,
      custom_fields_jsonb: [ :label, :value ]
    )
  end
end
