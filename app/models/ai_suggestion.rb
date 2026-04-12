class AiSuggestion < ApplicationRecord
  enum :suggestion_type, {
    task: "task",
    case_record: "case_record",
    recovery_sequence: "recovery_sequence",
    event: "event",
    digest: "digest"
  }, default: :task, validate: true
  enum :status, {
    pending: "pending",
    applied: "applied",
    dismissed: "dismissed",
    failed: "failed"
  }, default: :pending, validate: true

  belongs_to :workspace
  belongs_to :ai_run
  belongs_to :subject, polymorphic: true, optional: true
  belongs_to :applied_record, polymorphic: true, optional: true
  belongs_to :reviewer, class_name: "User", optional: true, inverse_of: :reviewed_ai_suggestions

  has_many :tasks, foreign_key: :ai_suggestion_id, dependent: :nullify, inverse_of: :ai_suggestion

  validates :title, :dedupe_key, presence: true
  validates :dedupe_key, uniqueness: { scope: [ :workspace_id, :status ] }
  validates :confidence, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 1 }
  validate :subject_must_belong_to_workspace

  scope :recent_first, -> { order(created_at: :desc) }

  private

  def subject_must_belong_to_workspace
    return if subject.blank?
    return unless subject.respond_to?(:workspace_id)
    return if subject.workspace_id == workspace_id

    errors.add(:subject, "must belong to the same workspace")
  end
end
