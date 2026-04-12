require "rails_helper"

RSpec.describe Ai::TriageRunner do
  it "creates deterministic suggestions and auto-applies safe task work" do
    workspace = create(:workspace, settings: { "ai" => { "enabled" => true, "provider_key" => "fake" } })
    owner = create(:user)
    customer = create(:customer, workspace: workspace, created_by: owner, name: "Harper Lane Homes")
    job = create(:job, workspace: workspace, customer: customer, owner: owner, title: "Stale job", status: "in_progress", ends_on: 2.days.ago.to_date)
    overdue_invoice = create(:invoice, workspace: workspace, customer: customer, job: job, status: "overdue", number: "INV-5000")
    no_show_appointment = create(:appointment, workspace: workspace, customer: customer, job: job, status: "no_show")
    case_record = create(:case_record, workspace: workspace, customer: customer, job: job, opened_by: owner, assignee: owner, title: "Evidence missing", evidence_requirements_text: "Signed policy\nCall log")

    run = described_class.call(workspace: workspace, actor: owner)

    expect(run).to be_completed
    expect(workspace.tasks.where(source: "ai_auto").pluck(:title)).to include(
      "Review recovery plan for INV-5000",
      "Close the loop on Stale job",
      "Gather evidence for Evidence missing"
    )
    expect(workspace.ai_suggestions.pending.where(suggestion_type: "case_record").pluck(:title)).to include("Open a no-show case for #{customer.display_name}")
    expect(workspace.events.where(event_type: "ai_signal_detected").count).to be >= 1
    expect(overdue_invoice.reload).to be_overdue
  end

  it "does not duplicate work on rerun" do
    workspace = create(:workspace, settings: { "ai" => { "enabled" => true, "provider_key" => "fake" } })
    owner = create(:user)
    customer = create(:customer, workspace: workspace, created_by: owner)
    job = create(:job, workspace: workspace, customer: customer, owner: owner, title: "Stale job", status: "in_progress", ends_on: 3.days.ago.to_date)

    described_class.call(workspace: workspace, actor: owner)
    expect do
      described_class.call(workspace: workspace, actor: owner)
    end.not_to change(Task, :count)
  end
end
