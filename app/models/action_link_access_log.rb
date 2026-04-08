class ActionLinkAccessLog < ApplicationRecord
  enum :request_kind, { view: "view", complete: "complete" }, validate: true
  enum :outcome, {
    allowed: "allowed",
    completed: "completed",
    expired: "expired",
    revoked: "revoked",
    throttled: "throttled"
  }, validate: true

  belongs_to :action_link

  scope :recent_for, ->(ip_address, window:) {
    where(ip_address: ip_address).where("accessed_at >= ?", window.ago)
  }
end
