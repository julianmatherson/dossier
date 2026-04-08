class CaseTask < ApplicationRecord
  self.table_name = "tasks"

  enum :status, {
    open: "open",
    in_progress: "in_progress",
    blocked: "blocked",
    completed: "completed"
  }, default: :open, validate: true

  belongs_to :workspace
  belongs_to :case_record, class_name: "CaseRecord", foreign_key: :case_id, inverse_of: :case_tasks
  belongs_to :assignee, class_name: "User", optional: true

  validates :title, presence: true

  before_validation :sync_completed_at

  private

  def sync_completed_at
    self.completed_at = status == "completed" ? (completed_at || Time.current) : nil
  end
end
