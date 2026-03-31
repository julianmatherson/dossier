class Integration < ApplicationRecord
  enum :status, { disconnected: "disconnected", connected: "connected", error: "error" }, default: :disconnected, validate: true

  belongs_to :workspace
  has_many :webhook_deliveries, dependent: :destroy

  validates :provider, presence: true
end
