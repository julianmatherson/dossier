class TasksController < AuthenticatedController
  before_action :require_tasks_access!
  before_action :set_task, only: :update

  def index
    @tasks = visible_workspace_tasks
    @open_tasks = @tasks.reject(&:completed?)
    @completed_tasks = @tasks.select(&:completed?).first(12)
  end

  def update
    if @task.update(task_params)
      record_audit!(auditable: @task, action: "task_updated", changes: @task.saved_changes) if @task.saved_changes.present?
      redirect_back fallback_location: workspace_tasks_path(workspace_slug: current_workspace.slug), notice: "Task updated."
    else
      redirect_back fallback_location: workspace_tasks_path(workspace_slug: current_workspace.slug), alert: @task.errors.full_messages.to_sentence
    end
  end

  private

  def require_tasks_access!
    return if tasks_access?

    redirect_to dashboard_path, alert: "Your role does not have access to that area."
  end

  def set_task
    @task = current_workspace.tasks.find(params[:id])
    raise ActiveRecord::RecordNotFound unless task_visible?(@task)
  end

  def task_params
    params.require(:task).permit(:status)
  end
end
