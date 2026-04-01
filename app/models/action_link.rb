class ActionLink < ApplicationRecord
  has_secure_token :token
  before_validation :ensure_token, on: :create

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
  validates :token, uniqueness: true

  def past_expiry?
    expires_at.present? && expires_at.past?
  end

  def available_for_completion?
    !completed? && !cancelled? && !past_expiry?
  end

  private

  def ensure_token
    self.token = self.class.generate_unique_secure_token if token.blank?
  end
end
