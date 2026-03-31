class Appointment < ApplicationRecord
  enum :status, {
    scheduled: "scheduled",
    confirmed: "confirmed",
    completed: "completed",
    no_show: "no_show",
    cancelled: "cancelled"
  }, default: :scheduled, validate: true

  belongs_to :workspace
  belongs_to :customer
  belongs_to :job
  belongs_to :assigned_user, class_name: "User", optional: true

  has_many :policy_acknowledgments, dependent: :nullify
  has_many :testimonial_requests, dependent: :nullify

  validates :starts_at, presence: true
end
