class SecurityAuditor
  def self.log(workspaces:, auditable:, action:, changes:, actor: nil)
    Array(workspaces).compact.uniq.each do |workspace|
      AuditEntry.create!(
        workspace: workspace,
        user: actor,
        auditable: auditable,
        action: action,
        changes_jsonb: changes
      )
    end
  end

  def self.log_for_user_workspaces(user:, auditable:, action:, changes:, actor: nil)
    workspaces = user.memberships.active.includes(:workspace).map(&:workspace)
    log(workspaces: workspaces, auditable: auditable, action: action, changes: changes, actor: actor)
  end
end
