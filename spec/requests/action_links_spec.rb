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
    expect(action_link.access_logs.order(:created_at).last.outcome).to eq("completed")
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
    expect(action_link.reload.status).to eq("expired")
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
    expect(action_link.status).to eq("expired")
  end

  it "renders and completes a policy acknowledgment signing link" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    customer = create(:customer, workspace: workspace, email: "harper@example.com")
    policy_template = create(:policy_template, workspace: workspace, name: "Model release", body: "Please approve the release terms.")
    acknowledgment = create(
      :policy_acknowledgment,
      workspace: workspace,
      policy_template: policy_template,
      customer: customer,
      appointment: nil,
      action_link: nil,
      status: "pending",
      acknowledged_at: nil,
      signer_name: nil,
      signer_email: nil,
      policy_snapshot_jsonb: policy_template.build_policy_snapshot
    )
    action_link = create(:action_link, workspace: workspace, subject: acknowledgment, action_type: "policy_acknowledgment", sent_to: customer.email)
    acknowledgment.update!(action_link: action_link)

    get action_link_path(action_link.token)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Model release")
    expect(response.body).to include("Sign and record acceptance")

    expect do
      patch complete_action_link_path(action_link.token), params: {
        policy_acknowledgment: {
          signer_name: "Harper Lane",
          signer_email: customer.email,
          accept_terms: "1"
        }
      }
    end.to change(Event, :count).by(1)

    expect(response).to redirect_to(action_link_path(action_link.token))
    expect(action_link.reload.status).to eq("completed")
    expect(acknowledgment.reload.status).to eq("acknowledged")
    expect(acknowledgment.signer_name).to eq("Harper Lane")
    expect(workspace.events.order(:created_at).last.event_type).to eq("terms_acknowledged")
  end

  it "rejects a policy acknowledgment without an accepted signature" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    customer = create(:customer, workspace: workspace, email: "harper@example.com")
    policy_template = create(:policy_template, workspace: workspace, name: "Service agreement")
    acknowledgment = create(
      :policy_acknowledgment,
      workspace: workspace,
      policy_template: policy_template,
      customer: customer,
      appointment: nil,
      action_link: nil,
      status: "pending",
      acknowledged_at: nil,
      signer_name: nil,
      signer_email: nil,
      policy_snapshot_jsonb: policy_template.build_policy_snapshot
    )
    action_link = create(:action_link, workspace: workspace, subject: acknowledgment, action_type: "policy_acknowledgment", sent_to: customer.email)
    acknowledgment.update!(action_link: action_link)

    expect do
      patch complete_action_link_path(action_link.token), params: {
        policy_acknowledgment: {
          signer_name: "",
          signer_email: customer.email,
          accept_terms: "0"
        }
      }
    end.not_to change(Event, :count)

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Signer name can&#39;t be blank.")
    expect(response.body).to include("Terms must be accepted before the action is recorded.")
    expect(action_link.reload.status).to eq("pending")
    expect(acknowledgment.reload.status).to eq("pending")
  end

  it "throttles repeated public access attempts" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    customer = create(:customer, workspace: workspace)
    job = create(:job, workspace: workspace, customer: customer)
    action_link = create(:action_link, workspace: workspace, subject: job)

    ActionLink::MAX_ACCESS_ATTEMPTS_PER_WINDOW.times do
      get action_link_path(action_link.token), headers: { "REMOTE_ADDR" => "203.0.113.1" }
    end

    get action_link_path(action_link.token), headers: { "REMOTE_ADDR" => "203.0.113.1" }

    expect(response).to have_http_status(:too_many_requests)
    expect(response.body).to include("Too many attempts")
    expect(action_link.access_logs.order(:created_at).last.outcome).to eq("throttled")
  end
end
