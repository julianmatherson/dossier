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
