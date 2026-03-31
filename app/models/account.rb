class Account < ApplicationRecord
  enum :status, { active: "active", trialing: "trialing", paused: "paused" }, default: :active, validate: true

  has_many :workspaces, dependent: :destroy
  has_many :roles, dependent: :destroy
  has_many :memberships, dependent: :destroy
  has_many :users, -> { distinct }, through: :memberships

  validates :name, :slug, presence: true
end
