require "rails_helper"

RSpec.describe "Privileged access controls", type: :request do
  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:owner_role) { create(:role, account: account, key: "owner", permissions_jsonb: { all: true }) }
  let(:operator_role) { create(:role, :operator_permissions, account: account) }

  it "shows session visibility and allows forced logout for workspace owners" do
    user = create(:user, mfa_enabled_at: Time.current)
    create(:membership, user: user, account: account, workspace: workspace, role: owner_role)
    _raw_token, extra_session = UserSession.issue_for(user: user, ip_address: "198.51.100.10", user_agent: "RSpec", mfa_verified_at: Time.current)

    sign_in user

    get workspace_settings_security_path(workspace_slug: workspace.slug)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Security")
    expect(response.body).to include("Force logout")

    delete workspace_settings_security_session_path(workspace_slug: workspace.slug, id: extra_session)

    expect(response).to redirect_to(workspace_settings_security_path(workspace_slug: workspace.slug))
    expect(extra_session.reload.revoked_at).to be_present
    expect(workspace.audit_entries.where(action: "session_revoked")).to exist
  end

  it "blocks non-privileged members from the security page" do
    user = create(:user)
    create(:membership, user: user, account: account, workspace: workspace, role: operator_role)

    sign_in user
    get workspace_settings_security_path(workspace_slug: workspace.slug)

    expect(response).to redirect_to(dashboard_path)
    expect(flash[:alert]).to eq("That area is limited to privileged platform and workspace owners.")
  end
end
