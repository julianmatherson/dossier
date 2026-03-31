class WebhookDelivery < ApplicationRecord
  enum :status, { received: "received", processed: "processed", failed: "failed", ignored: "ignored" }, default: :received, validate: true

  belongs_to :workspace, optional: true
  belongs_to :integration, optional: true

  validates :provider, presence: true
end
