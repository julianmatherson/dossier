class PaymentAttempt < ApplicationRecord
  enum :status, { pending: "pending", failed: "failed", succeeded: "succeeded" }, default: :pending, validate: true

  belongs_to :workspace
  belongs_to :payment, optional: true
  belongs_to :invoice, optional: true
end
