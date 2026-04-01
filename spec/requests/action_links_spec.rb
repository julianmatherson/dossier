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

  it "rejects completion for an expired public action link" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    customer = create(:customer, workspace: workspace)
    job = create(:job, workspace: workspace, customer: customer)
    action_link = create(:action_link, workspace: workspace, subject: job, expires_at: 1.day.ago)

    expect do
      patch complete_action_link_path(action_link.token)
    end.not_to change(Event, :count)

    expect(response).to have_http_status(:gone)
    expect(response.body).to include("Link expired")
    expect(action_link.reload.status).to eq("pending")
  end

  it "does not update expired links when they are viewed" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    customer = create(:customer, workspace: workspace)
    job = create(:job, workspace: workspace, customer: customer)
    action_link = create(:action_link, workspace: workspace, subject: job, expires_at: 1.day.ago, last_accessed_at: nil)

    get action_link_path(action_link.token)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Link expired")
    expect(action_link.reload.last_accessed_at).to be_nil
    expect(action_link.status).to eq("pending")
  end
end
