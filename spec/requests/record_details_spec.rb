require "rails_helper"

RSpec.describe "Record details", type: :request do
  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:role) { create(:role, account: account) }
  let(:user) { create(:user) }
  let!(:membership) { create(:membership, user: user, account: account, workspace: workspace, role: role) }
  let!(:customer) { create(:customer, workspace: workspace, created_by: user, name: "Harper Lane Homes") }
  let!(:job) { create(:job, workspace: workspace, customer: customer, owner: user, title: "Luxury listing package") }

  before do
    sign_in user
  end

  describe "appointments" do
    let!(:appointment) do
      create(
        :appointment,
        workspace: workspace,
        customer: customer,
        job: job,
        assigned_user: user,
        starts_at: 2.days.from_now.change(hour: 10, min: 0),
        status: "confirmed"
      )
    end

    it "renders the appointment inside the shared modal frame" do
      get workspace_appointment_path(workspace_slug: workspace.slug, id: appointment), headers: { "Turbo-Frame" => "modal" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('<turbo-frame id="modal">')
      expect(response.body).to include('aria-label="Edit appointment"')
      expect(response.body).to include('aria-label="Delete appointment"')
      expect(response.body).not_to include("Scheduled appointment")
    end
  end

  describe "invoices" do
    let!(:invoice) do
      create(
        :invoice,
        workspace: workspace,
        customer: customer,
        job: job,
        number: "INV-1024"
      )
    end

    it "updates and deletes an invoice through the new detail flow" do
      patch workspace_invoice_path(workspace_slug: workspace.slug, id: invoice), params: {
        invoice: {
          number: "INV-2048",
          status: "paid",
          total_cents: invoice.total_cents,
          balance_cents: 0,
          customer_id: customer.id,
          job_id: job.id
        }
      }

      expect(response).to redirect_to(workspace_invoice_path(workspace_slug: workspace.slug, id: invoice))
      expect(invoice.reload.number).to eq("INV-2048")
      expect(invoice.status).to eq("paid")

      expect do
        delete workspace_invoice_path(workspace_slug: workspace.slug, id: invoice)
      end.to change(Invoice, :count).by(-1)

      expect(response).to redirect_to(workspace_invoices_path(workspace_slug: workspace.slug))
    end
  end

  describe "case records" do
    let!(:case_record) do
      create(
        :case_record,
        workspace: workspace,
        customer: customer,
        job: job,
        opened_by: user,
        title: "Deposit dispute"
      )
    end

    let!(:case_task) { create(:case_task, workspace: workspace, case_record: case_record, assignee: user, title: "Call customer") }

    it "renders the case detail modal with tasks and actions" do
      get workspace_case_record_path(workspace_slug: workspace.slug, id: case_record), headers: { "Turbo-Frame" => "modal" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Deposit dispute")
      expect(response.body).to include("Call customer")
      expect(response.body).to include("Edit case")
      expect(response.body).to include("Delete case")
    end
  end

  describe "testimonial requests" do
    let!(:appointment) { create(:appointment, workspace: workspace, customer: customer, job: job, assigned_user: user) }
    let!(:testimonial_request) do
      create(
        :testimonial_request,
        workspace: workspace,
        customer: customer,
        job: job,
        appointment: appointment
      )
    end

    it "shows and updates the authenticated request detail page" do
      get workspace_testimonial_request_path(workspace_slug: workspace.slug, id: testimonial_request)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(testimonial_submission_url(testimonial_request.token))
      expect(response.body).to include("Edit request")

      patch workspace_testimonial_request_path(workspace_slug: workspace.slug, id: testimonial_request), params: {
        testimonial_request: {
          customer_id: customer.id,
          job_id: job.id,
          appointment_id: appointment.id,
          delivery_channel: "sms",
          status: "submitted"
        }
      }

      expect(response).to redirect_to(workspace_testimonial_request_path(workspace_slug: workspace.slug, id: testimonial_request))
      expect(testimonial_request.reload.delivery_channel).to eq("sms")
      expect(testimonial_request.status).to eq("submitted")
    end
  end

  describe "settings policies" do
    let!(:policy_template) do
      create(
        :policy_template,
        workspace: workspace,
        name: "Cancellation window"
      )
    end

    it "renders and updates policy template details" do
      get workspace_settings_policy_path(workspace_slug: workspace.slug, id: policy_template), headers: { "Turbo-Frame" => "modal" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Cancellation window")
      expect(response.body).to include("Edit policy")
      expect(response.body).to include("Generate signing link")

      patch workspace_settings_policy_path(workspace_slug: workspace.slug, id: policy_template), params: {
        policy_template: {
          name: "Updated cancellation window",
          category: "cancellation",
          version: 2,
          active: false,
          body: "Changes inside 24 hours require approval."
        }
      }

      expect(response).to redirect_to(workspace_settings_policy_path(workspace_slug: workspace.slug, id: policy_template))
      expect(policy_template.reload.name).to eq("Updated cancellation window")
      expect(policy_template).not_to be_active
    end

    it "renders the signing link generator inside the shared modal frame" do
      get request_signature_workspace_settings_policy_path(workspace_slug: workspace.slug, id: policy_template), headers: { "Turbo-Frame" => "modal" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('<turbo-frame id="modal">')
      expect(response.body).to include("Generate signing link")
      expect(response.body).to include("Cancellation window")
    end
  end

  describe "evidence packets" do
    let!(:appointment) { create(:appointment, workspace: workspace, customer: customer, job: job, assigned_user: user) }
    let!(:invoice) { create(:invoice, workspace: workspace, customer: customer, job: job) }

    it "renders the packet in the modal flow with clickable linked records" do
      get workspace_customer_evidence_packet_path(workspace_slug: workspace.slug, customer_id: customer), headers: { "Turbo-Frame" => "modal" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('<turbo-frame id="modal">')
      expect(response.body).to include(workspace_job_path(workspace_slug: workspace.slug, id: job))
      expect(response.body).to include(workspace_appointment_path(workspace_slug: workspace.slug, id: appointment))
      expect(response.body).to include(workspace_invoice_path(workspace_slug: workspace.slug, id: invoice))
    end
  end

  describe "testimonials index" do
    let!(:testimonial_request) { create(:testimonial_request, workspace: workspace, customer: customer, job: job) }
    let!(:testimonial) { create(:testimonial, workspace: workspace, customer: customer, testimonial_request: testimonial_request) }

    it "keeps testimonial rows targeted at the modal detail flow" do
      get workspace_testimonials_path(workspace_slug: workspace.slug)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(%(data-turbo-frame="modal"))
      expect(response.body).to include(workspace_testimonial_path(workspace_slug: workspace.slug, id: testimonial))
      expect(response.body).to include(workspace_testimonial_request_path(workspace_slug: workspace.slug, id: testimonial_request))
    end
  end
end
