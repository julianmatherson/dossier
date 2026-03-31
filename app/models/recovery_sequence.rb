class RecoverySequence < ApplicationRecord
  enum :status, {
    draft: "draft",
    active: "active",
    paused: "paused",
    completed: "completed",
    stopped: "stopped"
  }, default: :draft, validate: true

  belongs_to :workspace
  belongs_to :subject, polymorphic: true, optional: true

  validates :sequence_type, presence: true
end
