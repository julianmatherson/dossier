class Task < ApplicationRecord
  self.table_name = "tasks"

  enum :status, {
    open: "open",
    in_progress: "in_progress",
    blocked: "blocked",
    completed: "completed"
  }, default: :open, validate: true
  enum :priority, {
    low: "low",
    normal: "normal",
    high: "high",
    urgent: "urgent"
  }, default: :normal, validate: true
  enum :source, {
    manual: "manual",
    system: "system",
    ai_auto: "ai_auto",
    ai_suggested: "ai_suggested"
  }, default: :manual, validate: true

  belongs_to :workspace
  belongs_to :case_record, class_name: "CaseRecord", foreign_key: :case_id, optional: true
  belongs_to :subject, polymorphic: true, optional: true
  belongs_to :assignee, class_name: "User", optional: true, inverse_of: :assigned_tasks
  belongs_to :created_by, class_name: "User", optional: true, inverse_of: :created_tasks
  belongs_to :ai_suggestion, optional: true, inverse_of: :tasks

  validates :title, presence: true
  validate :subject_must_belong_to_workspace

  before_validation :sync_completed_at

  scope :recent_first, -> { order(due_on: :asc, updated_at: :desc, created_at: :desc) }
  scope :open_statuses, -> { where(status: %w[open in_progress blocked]) }

  private

  def subject_must_belong_to_workspace
    return if subject.blank?
    return unless subject.respond_to?(:workspace_id)
    return if subject.workspace_id == workspace_id

    errors.add(:subject, "must belong to the same workspace")
  end

  def sync_completed_at
    self.completed_at = status == "completed" ? (completed_at || Time.current) : nil
  end
end
