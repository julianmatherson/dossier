class AiRun < ApplicationRecord
  enum :trigger_mode, {
    manual: "manual",
    scheduled: "scheduled",
    source_event: "source_event"
  }, default: :manual, validate: true
  enum :run_type, {
    triage: "triage",
    digest: "digest",
    case_assist: "case_assist"
  }, default: :triage, validate: true
  enum :status, {
    pending: "pending",
    running: "running",
    completed: "completed",
    failed: "failed"
  }, default: :pending, validate: true
  enum :redaction_policy, {
    redacted: "redacted",
    full_context: "full_context",
    metadata_only: "metadata_only"
  }, default: :redacted, validate: true

  belongs_to :workspace
  belongs_to :actor, class_name: "User", optional: true, inverse_of: :ai_runs
  belongs_to :source, polymorphic: true, optional: true

  has_many :ai_suggestions, dependent: :destroy

  validates :provider_key, presence: true
end
