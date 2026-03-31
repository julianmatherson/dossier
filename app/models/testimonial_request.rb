class TestimonialRequest < ApplicationRecord
  enum :delivery_channel, { email: "email", sms: "sms" }, default: :email, validate: true
  enum :status, { pending: "pending", sent: "sent", submitted: "submitted", expired: "expired" }, default: :pending, validate: true

  belongs_to :workspace
  belongs_to :customer
  belongs_to :job, optional: true
  belongs_to :appointment, optional: true

  has_one :testimonial, dependent: :destroy

  validates :token, presence: true
end
