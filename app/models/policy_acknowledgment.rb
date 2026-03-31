class PolicyAcknowledgment < ApplicationRecord
  enum :status, { pending: "pending", acknowledged: "acknowledged", declined: "declined" }, default: :pending, validate: true

  belongs_to :workspace
  belongs_to :policy_template
  belongs_to :customer
  belongs_to :appointment, optional: true
  belongs_to :action_link, optional: true
end
