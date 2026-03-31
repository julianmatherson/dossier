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
  end
end
