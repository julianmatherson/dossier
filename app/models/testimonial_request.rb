class TestimonialRequest < ApplicationRecord
  has_secure_token :token
  before_validation :ensure_token, on: :create

  enum :delivery_channel, { email: "email", sms: "sms" }, default: :email, validate: true
  enum :status, { pending: "pending", sent: "sent", submitted: "submitted", expired: "expired" }, default: :pending, validate: true

  belongs_to :workspace
  belongs_to :customer
  belongs_to :job, optional: true
  belongs_to :appointment, optional: true

  has_one :testimonial, dependent: :destroy

  validates :token, presence: true
  validates :token, uniqueness: true

  def past_expiry?
    expires_at.present? && expires_at.past?
  end

  def accepting_submission?
    !past_expiry? && !submitted? && testimonial.blank?
  end

  private

  def ensure_token
    self.token = self.class.generate_unique_secure_token if token.blank?
  end
end
