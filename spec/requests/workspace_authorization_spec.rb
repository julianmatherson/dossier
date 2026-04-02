require "rails_helper"

RSpec.describe "Workspace authorization", type: :request do
  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:role) { create(:role, :operator_permissions, account: account) }
  let(:user) { create(:user, system_role: :operator) }
  let!(:membership) { create(:membership, user: user, account: account, workspace: workspace, role: role) }
  let!(:customer) { create(:customer, workspace: workspace, created_by: user, name: "Harper Lane Homes") }
  let!(:job) { create(:job, workspace: workspace, customer: customer, owner: user, title: "Luxury listing package") }
  let!(:appointment) do
    create(
      :appointment,
      workspace: workspace,
      customer: customer,
      job: job,
      assigned_user: user,
      starts_at: 2.days.from_now.change(hour: 10, min: 0)
    )
  end
  let!(:invoice) { create(:invoice, workspace: workspace, customer: customer, job: job, number: "INV-1024") }
  let!(:recovery_sequence) { create(:recovery_sequence, workspace: workspace, subject: invoice) }
  let!(:case_record) { create(:case_record, workspace: workspace, customer: customer, job: job, opened_by: user, title: "Deposit dispute") }
  let!(:policy_template) { create(:policy_template, workspace: workspace, name: "Cancellation window") }
  let!(:testimonial_request) do
    create(
      :testimonial_request,
      workspace: workspace,
      customer: customer,
      job: job,
      appointment: appointment
    )
  end
  let!(:testimonial) { create(:testimonial, workspace: workspace, customer: customer, testimonial_request: testimonial_request) }

  before do
    sign_in user
  end

  it "keeps operators inside their permitted modules" do
    get dashboard_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(workspace_customers_path(workspace_slug: workspace.slug))
    expect(response.body).to include(workspace_jobs_path(workspace_slug: workspace.slug))
    expect(response.body).to include(workspace_appointments_path(workspace_slug: workspace.slug))
    expect(response.body).not_to include(workspace_invoices_path(workspace_slug: workspace.slug))
    expect(response.body).not_to include(edit_workspace_settings_invoice_workflow_path(workspace_slug: workspace.slug))
    expect(response.body).not_to include(workspace_recovery_sequences_path(workspace_slug: workspace.slug))
    expect(response.body).not_to include(workspace_case_records_path(workspace_slug: workspace.slug))
    expect(response.body).not_to include(workspace_testimonials_path(workspace_slug: workspace.slug))
    expect(response.body).not_to include(workspace_settings_policies_path(workspace_slug: workspace.slug))
    expect(response.body).not_to include(workspace_settings_integrations_path(workspace_slug: workspace.slug))
    expect(response.body).to include("Upcoming appointments")
    expect(response.body).not_to include("Revenue at risk")
  end

  it "blocks operators from owner-only modules" do
    restricted_paths = [
      new_workspace_settings_policy_path(workspace_slug: workspace.slug),
      workspace_invoices_path(workspace_slug: workspace.slug),
      edit_workspace_settings_invoice_workflow_path(workspace_slug: workspace.slug),
      workspace_recovery_sequences_path(workspace_slug: workspace.slug),
      workspace_case_records_path(workspace_slug: workspace.slug),
      workspace_testimonials_path(workspace_slug: workspace.slug),
      workspace_testimonial_request_path(workspace_slug: workspace.slug, id: testimonial_request),
      workspace_settings_policy_path(workspace_slug: workspace.slug, id: policy_template),
      request_signature_workspace_settings_policy_path(workspace_slug: workspace.slug, id: policy_template),
      workspace_settings_integrations_path(workspace_slug: workspace.slug),
      workspace_customer_evidence_packet_path(workspace_slug: workspace.slug, customer_id: customer)
    ]

    restricted_paths.each do |path|
      get path

      expect(response).to redirect_to(dashboard_path)
      expect(flash[:alert]).to eq("Your role does not have access to that area.")
    end
  end

  it "still allows operators into customer, job, and appointment pages" do
    get workspace_customers_path(workspace_slug: workspace.slug)
    expect(response).to have_http_status(:ok)

    get workspace_jobs_path(workspace_slug: workspace.slug)
    expect(response).to have_http_status(:ok)

    get workspace_appointments_path(workspace_slug: workspace.slug)
    expect(response).to have_http_status(:ok)
  end

  it "hides billing and export details from customer records when the role lacks those permissions" do
    get workspace_customer_path(workspace_slug: workspace.slug, id: customer)

    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include(workspace_customer_evidence_packet_path(workspace_slug: workspace.slug, customer_id: customer))
    expect(response.body).not_to include("Billing")
    expect(response.body).not_to include(invoice.number)
  end
end
