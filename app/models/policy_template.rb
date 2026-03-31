class PolicyTemplate < ApplicationRecord
  enum :category, {
    deposit: "deposit",
    cancellation: "cancellation",
    refund: "refund",
    scope_change: "scope_change",
    completion: "completion"
  }, default: :deposit, validate: true

  belongs_to :workspace
  has_many :policy_acknowledgments, dependent: :restrict_with_exception

  validates :name, :body, presence: true
end
