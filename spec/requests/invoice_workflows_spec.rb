require "rails_helper"

RSpec.describe "Invoice workflows", type: :request do
  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:role) { create(:role, account: account) }
  let(:user) { create(:user) }
  let!(:membership) { create(:membership, user: user, account: account, workspace: workspace, role: role) }
  let!(:customer) { create(:customer, workspace: workspace, created_by: user, name: "Harper Lane Homes") }
  let!(:job) { create(:job, workspace: workspace, customer: customer, owner: user, title: "Luxury listing package") }
  let!(:appointment) { create(:appointment, workspace: workspace, customer: customer, job: job, assigned_user: user) }
  let!(:policy_template) { create(:policy_template, workspace: workspace, name: "Deposit terms", category: "deposit") }

  before do
    sign_in user
  end

  it "stores the invoice workflow profile with custom fields and a logo" do
    logo = Rack::Test::UploadedFile.new(Rails.root.join("app/assets/images/dossier-logo.png"), "image/png")

    patch workspace_settings_invoice_workflow_path(workspace_slug: workspace.slug), params: {
      invoice_profile: {
        company_name: "Northline Studio",
        company_email: "billing@northline.test",
        company_phone: "312-555-0100",
        company_address: "401 W Huron St\nChicago, IL 60654",
        default_message: "Thank you for trusting us with this project.",
        default_terms: "Payment is due within 10 days.",
        custom_field_labels_text: "Purchase order\nService window",
        company_logo: logo
      }
    }

    expect(response).to redirect_to(edit_workspace_settings_invoice_workflow_path(workspace_slug: workspace.slug))

    invoice_profile = workspace.reload.invoice_profile

    expect(invoice_profile.company_name).to eq("Northline Studio")
    expect(invoice_profile.company_email).to eq("billing@northline.test")
    expect(invoice_profile.field_definitions_jsonb).to eq(
      [
        { "label" => "Purchase order" },
        { "label" => "Service window" }
      ]
    )
    expect(invoice_profile.company_logo).to be_attached
  end

  it "keeps invoice setup inside the single invoices nav item" do
    get edit_workspace_settings_invoice_workflow_path(workspace_slug: workspace.slug)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(%(href="#{workspace_invoices_path(workspace_slug: workspace.slug)}"))
    expect(response.body).to include(%(app-nav__link is-active))
    expect(response.body).not_to include(%(href="#{edit_workspace_settings_invoice_workflow_path(workspace_slug: workspace.slug)}" class="app-nav__link))
  end

  it "generates an invoice with saved custom fields and acknowledged policy terms" do
    create(
      :invoice_profile,
      workspace: workspace,
      default_message: "Thank you for the opportunity to work together.",
      field_definitions_jsonb: [
        { "label" => "Purchase order" },
        { "label" => "Service window" }
      ]
    )
    create(
      :policy_acknowledgment,
      workspace: workspace,
      policy_template: policy_template,
      customer: customer,
      appointment: appointment,
      acknowledged_at: 1.day.ago
    )

    expect do
      post workspace_invoices_path(workspace_slug: workspace.slug), params: {
        invoice: {
          customer_id: customer.id,
          job_id: job.id,
          number: "INV-2048",
          summary: "Luxury listing package",
          status: "issued",
          due_on: 10.days.from_now.to_date,
          total_cents: 50_000,
          balance_cents: 50_000,
          custom_fields_jsonb: [
            { label: "Purchase order", value: "PO-9001" },
            { label: "Service window", value: "April 4, 2026" }
          ]
        }
      }
    end.to change(Invoice, :count).by(1).and change(Event, :count).by(1)

    invoice = workspace.invoices.find_by!(number: "INV-2048")

    expect(response).to redirect_to(workspace_invoice_path(workspace_slug: workspace.slug, id: invoice))
    expect(invoice.notes).to eq("Thank you for the opportunity to work together.")
    expect(invoice.custom_fields_jsonb).to include(hash_including("label" => "Purchase order", "value" => "PO-9001"))
    expect(invoice.policy_snapshot_jsonb.first["name"]).to eq("Deposit terms")
    expect(workspace.events.find_by(subject: invoice, event_type: "invoice_generated")).to be_present
  end
end
