require "rails_helper"

RSpec.describe "Page tutorials", type: :request do
  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:role) { create(:role, account: account) }
  let(:user) { create(:user) }
  let!(:membership) { create(:membership, user: user, account: account, workspace: workspace, role: role) }
  let!(:customer) { create(:customer, workspace: workspace, created_by: user) }
  let!(:job) { create(:job, workspace: workspace, customer: customer, owner: user) }

  before do
    sign_in user
  end

  it "renders a page guide for the main workspace screens" do
    pages = [
      [ dashboard_path, "Dashboard guide", "dashboard#show" ],
      [ workspace_customers_path(workspace_slug: workspace.slug), "Customers guide", "customers#index" ],
      [ workspace_customer_path(workspace_slug: workspace.slug, id: customer.id), "Customer record guide", "customers#show" ],
      [ new_workspace_customer_path(workspace_slug: workspace.slug), "New customer guide", "customers#new" ],
      [ workspace_jobs_path(workspace_slug: workspace.slug), "Jobs guide", "jobs#index" ],
      [ workspace_job_path(workspace_slug: workspace.slug, id: job.id), "Job guide", "jobs#show" ],
      [ new_workspace_job_path(workspace_slug: workspace.slug), "New job guide", "jobs#new" ],
      [ workspace_appointments_path(workspace_slug: workspace.slug), "Appointments guide", "appointments#index" ],
      [ new_workspace_appointment_path(workspace_slug: workspace.slug), "New appointment guide", "appointments#new" ],
      [ workspace_invoices_path(workspace_slug: workspace.slug), "Invoices guide", "invoices#index" ],
      [ new_workspace_invoice_path(workspace_slug: workspace.slug), "Generate invoice guide", "invoices#new" ],
      [ edit_workspace_settings_invoice_workflow_path(workspace_slug: workspace.slug), "Invoice workflow guide", "settings/invoice_workflows#edit" ],
      [ workspace_recovery_sequences_path(workspace_slug: workspace.slug), "Recovery guide", "recovery_sequences#index" ],
      [ workspace_case_records_path(workspace_slug: workspace.slug), "Cases guide", "case_records#index" ],
      [ workspace_testimonials_path(workspace_slug: workspace.slug), "Testimonials guide", "testimonials#index" ],
      [ workspace_settings_policies_path(workspace_slug: workspace.slug), "Policies guide", "settings/policies#index" ],
      [ workspace_settings_integrations_path(workspace_slug: workspace.slug), "Integrations guide", "settings/integrations#index" ],
      [ workspace_customer_evidence_packet_path(workspace_slug: workspace.slug, customer_id: customer.id), "Evidence packet guide", "evidence_packets#show" ]
    ]

    aggregate_failures do
      pages.each do |path, title, key|
        get path

        expect(response).to have_http_status(:ok), path
        expect(response.body).to include("Page guide"), path
        expect(response.body).to include(title), path
        expect(response.body).to include(%(data-page-tutorial-key-value="#{key}")), path
      end
    end
  end
end
