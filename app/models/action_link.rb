class ActionLink < ApplicationRecord
  enum :status, {
    pending: "pending",
    viewed: "viewed",
    completed: "completed",
    expired: "expired",
    cancelled: "cancelled"
  }, default: :pending, validate: true

  belongs_to :workspace
  belongs_to :subject, polymorphic: true, optional: true

  validates :token, :action_type, presence: true

  def past_expiry?
    expires_at.present? && expires_at.past?
  end
end
