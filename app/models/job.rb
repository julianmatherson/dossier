class Job < ApplicationRecord
  enum :status, {
    draft: "draft",
    scheduled: "scheduled",
    in_progress: "in_progress",
    completed: "completed",
    disputed: "disputed"
  }, default: :draft, validate: true

  belongs_to :workspace
  belongs_to :customer
  belongs_to :owner, class_name: "User", optional: true

  has_many :appointments, dependent: :destroy
  has_many :invoices, dependent: :nullify
  has_many :messages, dependent: :nullify
  has_many :testimonial_requests, dependent: :nullify
  has_many :case_records, class_name: "CaseRecord", dependent: :nullify

  validates :title, presence: true
end
