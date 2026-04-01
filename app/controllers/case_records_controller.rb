class CaseRecordsController < AuthenticatedController
  require_workspace_permission :cases

  before_action :set_case_record, only: [ :show, :edit, :update, :destroy ]

  def index
    @case_records = current_workspace.case_records.includes(:customer, :job, :case_tasks).order(updated_at: :desc)
  end

  def show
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
    @case_record = current_workspace.case_records.includes(:customer, :job, :opened_by, case_tasks: :assignee).find(params[:id])
  end

  def case_record_params
    params.require(:case_record).permit(:customer_id, :job_id, :title, :summary, :status, :priority, :opened_at, :closed_at)
  end
end
