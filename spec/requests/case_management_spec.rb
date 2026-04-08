require "rails_helper"

RSpec.describe "Case management", type: :request do
  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:role) { create(:role, account: account, permissions_jsonb: { all: true }) }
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
      starts_at: 2.days.from_now.change(hour: 10, min: 0)
    )
  end
  let!(:invoice) { create(:invoice, workspace: workspace, customer: customer, job: job, number: "INV-2048") }

  before do
    sign_in user
  end

  it "creates a case from linked invoice and appointment context" do
    expect do
      post workspace_case_records_path(workspace_slug: workspace.slug), params: {
        case_record: {
          customer_id: customer.id,
          job_id: job.id,
          appointment_id: appointment.id,
          invoice_id: invoice.id,
          assignee_id: user.id,
          title: "Invoice follow-up for #{invoice.number}",
          summary: "Customer disputed the deposit charge.",
          case_type: "dispute",
          status: "open",
          priority: "high",
          outcome: "pending",
          due_at: 2.days.from_now.change(hour: 17, min: 0),
          evidence_requirements_text: "Signed deposit policy\nPayment failure notice"
        }
      }
    end.to change(CaseRecord, :count).by(1).and change(Event, :count).by(1)

    case_record = workspace.case_records.order(:created_at).last

    expect(response).to redirect_to(workspace_case_record_path(workspace_slug: workspace.slug, id: case_record))
    expect(case_record.invoice).to eq(invoice)
    expect(case_record.appointment).to eq(appointment)
    expect(case_record.assignee).to eq(user)
    expect(case_record.evidence_requirements_jsonb).to eq([ "Signed deposit policy", "Payment failure notice" ])
    expect(workspace.events.order(:created_at).last.event_type).to eq("case_opened")
  end

  it "creates and completes case tasks" do
    case_record = create(:case_record, workspace: workspace, customer: customer, job: job, appointment: appointment, invoice: invoice, opened_by: user, assignee: user)

    expect do
      post workspace_case_record_case_tasks_path(workspace_slug: workspace.slug, case_record_id: case_record), params: {
        case_task: {
          title: "Call customer",
          description: "Review what was signed before escalating.",
          assignee_id: user.id,
          due_on: Date.current + 1.day,
          status: "open"
        }
      }
    end.to change(CaseTask, :count).by(1)

    task = case_record.case_tasks.order(:created_at).last

    expect(response).to redirect_to(workspace_case_record_path(workspace_slug: workspace.slug, id: case_record))
    expect(task.assignee).to eq(user)
    expect(task.due_on).to eq(Date.current + 1.day)

    patch workspace_case_record_case_task_path(workspace_slug: workspace.slug, case_record_id: case_record, id: task), params: {
      case_task: {
        status: "completed"
      }
    }

    expect(response).to redirect_to(workspace_case_record_path(workspace_slug: workspace.slug, id: case_record))
    expect(task.reload).to be_completed
    expect(task.completed_at).to be_present
  end
end
