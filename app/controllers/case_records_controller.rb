class CaseRecordsController < AuthenticatedController
  def index
    @case_records = current_workspace.case_records.includes(:customer, :job, :case_tasks).order(updated_at: :desc)
  end
end
