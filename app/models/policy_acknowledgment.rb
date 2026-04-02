class PolicyAcknowledgment < ApplicationRecord
  enum :status, { pending: "pending", acknowledged: "acknowledged", declined: "declined" }, default: :pending, validate: true

  belongs_to :workspace
  belongs_to :policy_template
  belongs_to :customer
  belongs_to :appointment, optional: true
  belongs_to :action_link, optional: true

  has_one_attached :source_document

  before_validation :sync_policy_snapshot_from_template, on: :create

  def policy_snapshot
    policy_snapshot_jsonb.presence || policy_template&.build_policy_snapshot || {}
  end

  private

  def sync_policy_snapshot_from_template
    return if policy_snapshot_jsonb.present?
    return if policy_template.blank?

    self.policy_snapshot_jsonb = policy_template.build_policy_snapshot
  end
end
