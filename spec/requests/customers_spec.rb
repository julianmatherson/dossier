require "rails_helper"

RSpec.describe "Customers", type: :request do
  it "creates a customer inside the current workspace" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    role = create(:role, account: account)
    user = create(:user)
    create(:membership, user: user, account: account, workspace: workspace, role: role)

    sign_in user

    expect do
      post workspace_customers_path(workspace_slug: workspace.slug), params: {
        customer: {
          name: "River House",
          email: "river@example.com",
          status: "active"
        }
      }
    end.to change(Customer, :count).by(1)

    expect(response).to redirect_to(workspace_customer_path(workspace_slug: workspace.slug, id: Customer.last.id))
  end

  it "blocks suspended memberships from workspace-scoped pages" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    role = create(:role, account: account)
    user = create(:user)
    create(:membership, user: user, account: account, workspace: workspace, role: role, status: "suspended")

    sign_in user
    get workspace_customers_path(workspace_slug: workspace.slug)

    expect(response).to redirect_to(root_path)
  end
end
