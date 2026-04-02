require "rails_helper"

RSpec.describe "Policies management", type: :request do
  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:role) { create(:role, account: account) }
  let(:user) { create(:user) }
  let!(:membership) { create(:membership, user: user, account: account, workspace: workspace, role: role) }
  let!(:customer) { create(:customer, workspace: workspace, created_by: user, name: "Harper Lane Homes", email: "client@example.com") }
  let!(:job) { create(:job, workspace: workspace, customer: customer, owner: user, title: "Luxury listing package") }
  let!(:appointment) { create(:appointment, workspace: workspace, customer: customer, job: job, assigned_user: user) }

  before do
    sign_in user
  end

  it "creates a PDF-backed policy template" do
    pdf = Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/sample-policy.pdf"), "application/pdf")

    expect do
      post workspace_settings_policies_path(workspace_slug: workspace.slug), params: {
        policy_template: {
          name: "Client release",
          category: "completion",
          content_mode: "uploaded_pdf",
          version: 1,
          active: true,
          body: "Client signatures are captured against the uploaded release document.",
          source_document: pdf
        }
      }
    end.to change(PolicyTemplate, :count).by(1)

    policy_template = workspace.reload.policy_templates.find_by!(name: "Client release")

    expect(response).to redirect_to(workspace_settings_policy_path(workspace_slug: workspace.slug, id: policy_template))
    expect(policy_template.content_mode).to eq("uploaded_pdf")
    expect(policy_template.source_document).to be_attached
  end

  it "creates a signing link from a managed policy" do
    policy_template = create(
      :policy_template,
      workspace: workspace,
      name: "Cancellation window",
      category: "cancellation",
      body: "Changes within 24 hours require approval."
    )

    expect do
      post create_signature_request_workspace_settings_policy_path(workspace_slug: workspace.slug, id: policy_template), params: {
        policy_request: {
          customer_id: customer.id,
          appointment_id: appointment.id,
          sent_to: "client@example.com",
          expires_at: 5.days.from_now.strftime("%Y-%m-%dT%H:%M")
        }
      }
    end.to change(PolicyAcknowledgment, :count).by(1).and change(ActionLink, :count).by(1)

    acknowledgment = workspace.policy_acknowledgments.order(:created_at).last

    expect(response).to redirect_to(workspace_settings_policy_path(workspace_slug: workspace.slug, id: policy_template))
    expect(acknowledgment.status).to eq("pending")
    expect(acknowledgment.policy_snapshot["name"]).to eq("Cancellation window")
    expect(acknowledgment.action_link.action_type).to eq("policy_acknowledgment")
    expect(acknowledgment.action_link.sent_to).to eq("client@example.com")
  end
end
