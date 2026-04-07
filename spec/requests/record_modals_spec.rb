require "rails_helper"

RSpec.describe "Record modals", type: :request do
  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:role) { create(:role, account: account) }
  let(:user) { create(:user) }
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
      location: "123 Main St",
      notes: "Gate code is 1144.",
      status: "confirmed"
    )
  end
  let!(:invoice_profile) { create(:invoice_profile, workspace: workspace) }
  let!(:invoice) do
    create(
      :invoice,
      workspace: workspace,
      customer: customer,
      job: job,
      number: "INV-2048",
      notes: "Thank you for the opportunity to work together.",
      custom_fields_jsonb: [ { "label" => "Service window", "value" => "Morning" } ],
      policy_snapshot_jsonb: [
        {
          "name" => "Deposit policy",
          "category" => "deposit",
          "version" => 1,
          "body" => "A signed deposit reserves the appointment.",
          "acknowledged_at" => 1.day.ago.iso8601
        }
      ]
    )
  end
  let!(:recovery_sequence) do
    create(
      :recovery_sequence,
      workspace: workspace,
      subject: invoice,
      sequence_type: "deposit_follow_up",
      metadata_jsonb: {
        "owner" => "ops.lead@example.com",
        "cadence" => "same-day retry"
      }
    )
  end
  let!(:policy_template) do
    create(
      :policy_template,
      workspace: workspace,
      name: "Deposit authorization",
      active: true
    )
  end
  let!(:case_record) do
    create(
      :case_record,
      workspace: workspace,
      customer: customer,
      job: job,
      opened_by: user,
      title: "Missing access instructions"
    )
  end
  let!(:testimonial_request) do
    create(
      :testimonial_request,
      workspace: workspace,
      customer: customer,
      job: job,
      appointment: appointment
    )
  end
  let!(:testimonial) do
    create(
      :testimonial,
      workspace: workspace,
      customer: customer,
      testimonial_request: testimonial_request,
      video_url: "https://example.com/testimonial"
    )
  end

  before do
    sign_in user
  end

  def turbo_modal_headers
    { "Turbo-Frame" => "modal" }
  end

  it "renders the core record modals with the shared record modal structure" do
    modal_requests = {
      appointment: workspace_appointment_path(workspace_slug: workspace.slug, id: appointment),
      job: workspace_job_path(workspace_slug: workspace.slug, id: job),
      customer: workspace_customer_path(workspace_slug: workspace.slug, id: customer),
      policy: workspace_settings_policy_path(workspace_slug: workspace.slug, id: policy_template),
      case_record: workspace_case_record_path(workspace_slug: workspace.slug, id: case_record),
      testimonial_request: workspace_testimonial_request_path(workspace_slug: workspace.slug, id: testimonial_request),
      testimonial: workspace_testimonial_path(workspace_slug: workspace.slug, id: testimonial)
    }

    modal_requests.each_value do |path|
      get path, headers: turbo_modal_headers

      aggregate_failures(path) do
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('<turbo-frame id="modal">')
        expect(response.body).to include('class="record-modal"')
        expect(response.body).to include("record-modal__actions")
        expect(response.body).to include("record-modal__detail-grid")
      end
    end
  end

  it "renders invoices with the shared modal sections instead of the old invoice microscreen" do
    get workspace_invoice_path(workspace_slug: workspace.slug, id: invoice), headers: turbo_modal_headers

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Invoice details")
    expect(response.body).to include("Generation context")
    expect(response.body).to include("Collection context")
    expect(response.body).to include("Terms and acknowledgments")
    expect(response.body).to include("record-modal__panel-stack")
    expect(response.body).not_to include("invoice-sheet")
  end

  it "renders recovery payloads inside the shared payload panel" do
    get workspace_recovery_sequence_path(workspace_slug: workspace.slug, id: recovery_sequence), headers: turbo_modal_headers

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Sequence payload")
    expect(response.body).to include("record-modal__panel--payload")
    expect(response.body).not_to include("record-pre")
  end

  it "uses state pills for policy modals instead of category pills" do
    get workspace_settings_policy_path(workspace_slug: workspace.slug, id: policy_template), headers: turbo_modal_headers

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("status-badge--active")
    expect(response.body).not_to include("status-badge--deposit")
  end
end
