require "rails_helper"

RSpec.describe "Dashboard", type: :request do
  it "renders for a signed-in workspace user" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    role = create(:role, account: account)
    user = create(:user)
    create(:membership, user: user, account: account, workspace: workspace, role: role)

    sign_in user
    get dashboard_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(workspace.name)
    expect(response.body).to include("app-topbar")
    expect(response.body).to include("Page guide")
    expect(response.body).to include("Sign out")
    expect(response.body).not_to include("Signed in as")
    expect(response.body).to include("app-topbar__brand")
    expect(response.body).to include("app-topbar__workspace")
    expect(response.body).not_to include("app-sidebar__workspace")
    expect(response.body).to include("Active team")
    expect(response.body).to include("Proof on hand")
    expect(response.body).to include("Requests live")
    expect(response.body).to include("Collected")
    expect(response.body).to include("dashboard-signal__track-fill")
    expect(response.body).not_to include("--signal-fill")
    expect(response.body).to include("Customer records")
    expect(response.body).to include("Counts customer contacts and client organizations currently stored in this workspace and visible to your role.")
    expect(response.body).to include("Appointment load")
    expect(response.body).to include("Compares future appointments against the other live dashboard signals.")
    expect(response.body).to include("Collected revenue")
    expect(response.body).to include("Adds up successful payments recorded in this workspace.")
  end

  it "hides restricted supplemental metrics for limited roles" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    role = create(:role, :operator_permissions, account: account)
    user = create(:user)
    create(:membership, user: user, account: account, workspace: workspace, role: role)

    sign_in user
    get dashboard_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Active team")
    expect(response.body).not_to include("Proof on hand")
    expect(response.body).not_to include("Requests live")
    expect(response.body).not_to include("Collected")
    expect(response.body).not_to include("Cases open")
  end

  it "blocks suspended memberships from the authenticated shell" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    role = create(:role, account: account)
    user = create(:user)
    create(:membership, user: user, account: account, workspace: workspace, role: role, status: "suspended")

    sign_in user
    get dashboard_path

    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to eq("Your account is not assigned to an active workspace.")
  end
end
