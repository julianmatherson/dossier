require "rails_helper"

RSpec.describe "Action links", type: :request do
  it "completes a public action link" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    customer = create(:customer, workspace: workspace)
    job = create(:job, workspace: workspace, customer: customer)
    action_link = create(:action_link, workspace: workspace, subject: job)

    patch complete_action_link_path(action_link.token)

    expect(response).to redirect_to(action_link_path(action_link.token))
    expect(action_link.reload.status).to eq("completed")
  end
end
