class Invoice < ApplicationRecord
  enum :status, {
    draft: "draft",
    issued: "issued",
    overdue: "overdue",
    paid: "paid",
    uncollectible: "uncollectible"
  }, default: :draft, validate: true

  belongs_to :workspace
  belongs_to :customer
  belongs_to :job, optional: true

  has_many :payments, dependent: :destroy
  has_many :payment_attempts, dependent: :destroy
end
