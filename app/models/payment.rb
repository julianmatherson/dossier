class Payment < ApplicationRecord
  enum :status, {
    pending: "pending",
    succeeded: "succeeded",
    failed: "failed",
    refunded: "refunded"
  }, default: :pending, validate: true

  belongs_to :workspace
  belongs_to :invoice, optional: true

  has_many :payment_attempts, dependent: :destroy
end
