class Membership < ApplicationRecord
  enum :status, { active: "active", invited: "invited", suspended: "suspended" }, default: :active, validate: true

  belongs_to :user
  belongs_to :account
  belongs_to :workspace
  belongs_to :role

  validates :user_id, uniqueness: { scope: :workspace_id }

  after_update_commit :audit_role_change, if: :saved_change_to_role_id?

  private

  def audit_role_change
    SecurityAuditor.log(
      workspaces: [ workspace ],
      auditable: self,
      action: "membership_role_changed",
      changes: saved_changes.slice("role_id"),
      actor: Current.user || user
    )
  end
end
