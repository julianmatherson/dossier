require "rails_helper"

RSpec.describe Membership, type: :model do
  it "records a role-change audit entry inside the workspace" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    owner_role = create(:role, account: account, key: "owner", permissions_jsonb: { all: true })
    operator_role = create(:role, :operator_permissions, account: account)
    actor = create(:user)
    member = create(:user)
    membership = create(:membership, user: member, account: account, workspace: workspace, role: operator_role)

    Current.user = actor

    expect do
      membership.update!(role: owner_role)
    end.to change(AuditEntry, :count).by(1)

    expect(workspace.audit_entries.order(:created_at).last.action).to eq("membership_role_changed")
  ensure
    Current.reset
  end
end
