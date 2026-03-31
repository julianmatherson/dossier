class Customer < ApplicationRecord
  enum :status, { lead: "lead", active: "active", archived: "archived" }, default: :active, validate: true

  belongs_to :workspace
  belongs_to :created_by, class_name: "User", optional: true

  has_many :jobs, dependent: :destroy
  has_many :appointments, dependent: :destroy
  has_many :invoices, dependent: :destroy
  has_many :policy_acknowledgments, dependent: :nullify
  has_many :testimonial_requests, dependent: :nullify
  has_many :testimonials, dependent: :nullify
  has_many :case_records, class_name: "CaseRecord", dependent: :nullify

  validates :name, presence: true

  def display_name
    company_name.presence || name
  end
end
