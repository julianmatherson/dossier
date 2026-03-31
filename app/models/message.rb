class Message < ApplicationRecord
  enum :direction, { outbound: "outbound", inbound: "inbound" }, default: :outbound, validate: true
  enum :channel, { email: "email", sms: "sms", internal: "internal" }, default: :email, validate: true
  enum :status, { draft: "draft", sent: "sent", delivered: "delivered", failed: "failed" }, default: :draft, validate: true

  belongs_to :workspace
  belongs_to :customer, optional: true
  belongs_to :job, optional: true
  belongs_to :action_link, optional: true
end
