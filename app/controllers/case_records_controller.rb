class CaseRecordsController < AuthenticatedController
  require_workspace_permission :cases

  before_action :set_case_record, only: [ :show, :edit, :update, :destroy ]
  before_action :load_case_form_collections, only: [ :show, :new, :create, :edit, :update ]
  before_action :load_case_context, only: [ :show, :edit, :update ]

  def index
    @case_records = current_workspace.case_records
      .includes(:customer, :job, :invoice, :appointment, :assignee, :case_tasks)
      .order(updated_at: :desc)
  end

  def show
  end

  def new
    @case_record = current_workspace.case_records.new(
      status: :open,
      priority: :normal,
      case_type: inferred_case_type,
      outcome: :pending,
      opened_by: current_user,
      assignee: current_user
    )
    apply_source_context(@case_record)
  end

  def create
    @case_record = current_workspace.case_records.new(case_record_params)
    @case_record.opened_by ||= current_user
    @case_record.assignee ||= current_user

    if @case_record.save
      EventWriter.call(
        workspace: current_workspace,
        event_type: "case_opened",
        subject: @case_record,
        actor: current_user,
        payload: { summary: "Case opened: #{@case_record.title}." }
      )
      record_audit!(auditable: @case_record, action: "case_record_created", changes: @case_record.attributes)
      redirect_to workspace_case_record_path(workspace_slug: current_workspace.slug, id: @case_record), notice: "Case opened."
    else
      load_case_context
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @case_record.update(case_record_params)
      record_audit!(auditable: @case_record, action: "case_record_updated", changes: @case_record.saved_changes) if @case_record.saved_changes.present?
      redirect_to workspace_case_record_path(workspace_slug: current_workspace.slug, id: @case_record), notice: "Case updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    snapshot = @case_record.attributes
    @case_record.destroy!
    record_audit!(auditable: @case_record, action: "case_record_deleted", changes: snapshot)
    redirect_to workspace_case_records_path(workspace_slug: current_workspace.slug), notice: "Case deleted."
  end

  private

  def set_case_record
    @case_record = current_workspace.case_records.includes(
      :customer,
      :job,
      :appointment,
      :invoice,
      :opened_by,
      :assignee,
      case_tasks: :assignee
    ).find(params[:id])
  end

  def case_record_params
    params.require(:case_record).permit(
      :customer_id,
      :job_id,
      :appointment_id,
      :invoice_id,
      :assignee_id,
      :title,
      :summary,
      :status,
      :priority,
      :case_type,
      :outcome,
      :opened_at,
      :closed_at,
      :due_at,
      :evidence_requirements_text
    )
  end

  def load_case_form_collections
    @case_customers = current_workspace.customers.order(:name)
    @case_jobs = current_workspace.jobs.includes(:customer).order(:title)
    @case_appointments = current_workspace.appointments.includes(:customer, :job).order(starts_at: :desc)
    @case_invoices = current_workspace.invoices.includes(:customer, :job).order(created_at: :desc)
    @case_assignees = current_workspace.users.order(:first_name, :last_name, :email)
  end

  def load_case_context
    case_record = @case_record || current_workspace.case_records.new
    @related_invoice = case_record.invoice
    @related_appointment = case_record.appointment
    @case_payments = @related_invoice.present? ? @related_invoice.payments.order(paid_at: :desc, created_at: :desc) : Payment.none
    @case_payment_attempts = @related_invoice.present? ? @related_invoice.payment_attempts.order(attempted_at: :desc, created_at: :desc) : PaymentAttempt.none
    @case_policy_acknowledgments = policy_acknowledgments_for(case_record)
    @case_events = current_workspace.events.where(subject: related_subjects(case_record)).order(occurred_at: :desc).limit(25)
  end

  def apply_source_context(case_record)
    source_customer = find_workspace_record(current_workspace.customers, params[:customer_id])
    source_job = find_workspace_record(current_workspace.jobs, params[:job_id])
    source_appointment = find_workspace_record(current_workspace.appointments, params[:appointment_id])
    source_invoice = find_workspace_record(current_workspace.invoices, params[:invoice_id])

    case_record.customer ||= source_customer || source_invoice&.customer || source_appointment&.customer || source_job&.customer
    case_record.job ||= source_job || source_invoice&.job || source_appointment&.job
    case_record.appointment ||= source_appointment
    case_record.invoice ||= source_invoice
    case_record.title = case_record.title.presence || suggested_title_for(source_invoice, source_appointment, source_job, source_customer)
    case_record.summary = case_record.summary.presence || suggested_summary_for(source_invoice, source_appointment, source_job)
  end

  def inferred_case_type
    return :payment_recovery if params[:invoice_id].present?
    return :no_show if params[:appointment_id].present?

    :general
  end

  def find_workspace_record(scope, id)
    return if id.blank?

    scope.find_by(id: id)
  end

  def suggested_title_for(invoice, appointment, job, customer)
    if invoice.present?
      "Invoice follow-up for #{invoice.number}"
    elsif appointment.present?
      "Appointment follow-up for #{appointment.customer.display_name}"
    elsif job.present?
      "Job review for #{job.title}"
    elsif customer.present?
      "Customer follow-up for #{customer.display_name}"
    else
      "New case"
    end
  end

  def suggested_summary_for(invoice, appointment, job)
    if invoice.present?
      "Review payment history, attached policies, and next recovery steps for #{invoice.number}."
    elsif appointment.present?
      "Document what happened around the appointment and identify the evidence needed to resolve the issue."
    elsif job.present?
      "Capture the delivery history, scope changes, and follow-up needed for this job."
    else
      ""
    end
  end

  def related_subjects(case_record)
    [
      case_record,
      case_record.customer,
      case_record.job,
      case_record.appointment,
      case_record.invoice
    ].compact.select(&:persisted?)
  end

  def policy_acknowledgments_for(case_record)
    return PolicyAcknowledgment.none if case_record.customer.blank?

    scope = current_workspace.policy_acknowledgments.includes(:policy_template, :appointment).order(created_at: :desc)
    scope = scope.where(customer: case_record.customer) if case_record.customer.present?
    scope = scope.where(appointment: case_record.appointment) if case_record.appointment.present?
    scope.limit(8)
  end
end
