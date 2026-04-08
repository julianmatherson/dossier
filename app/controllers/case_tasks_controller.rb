class CaseTasksController < AuthenticatedController
  require_workspace_permission :cases

  before_action :set_case_record
  before_action :set_case_task, only: [ :update, :destroy ]

  def create
    @case_task = current_workspace.case_tasks.new(case_task_params.merge(case_record: @case_record))

    if @case_task.save
      record_audit!(auditable: @case_task, action: "case_task_created", changes: @case_task.attributes)
      redirect_to workspace_case_record_path(workspace_slug: current_workspace.slug, id: @case_record), notice: "Task added."
    else
      redirect_to workspace_case_record_path(workspace_slug: current_workspace.slug, id: @case_record), alert: @case_task.errors.full_messages.to_sentence
    end
  end

  def update
    if @case_task.update(case_task_params)
      record_audit!(auditable: @case_task, action: "case_task_updated", changes: @case_task.saved_changes) if @case_task.saved_changes.present?
      redirect_to workspace_case_record_path(workspace_slug: current_workspace.slug, id: @case_record), notice: "Task updated."
    else
      redirect_to workspace_case_record_path(workspace_slug: current_workspace.slug, id: @case_record), alert: @case_task.errors.full_messages.to_sentence
    end
  end

  def destroy
    snapshot = @case_task.attributes
    @case_task.destroy!
    record_audit!(auditable: @case_task, action: "case_task_deleted", changes: snapshot)
    redirect_to workspace_case_record_path(workspace_slug: current_workspace.slug, id: @case_record), notice: "Task removed."
  end

  private

  def set_case_record
    @case_record = current_workspace.case_records.find(params[:case_record_id])
  end

  def set_case_task
    @case_task = @case_record.case_tasks.find(params[:id])
  end

  def case_task_params
    params.require(:case_task).permit(:title, :description, :status, :assignee_id, :due_on)
  end
end
