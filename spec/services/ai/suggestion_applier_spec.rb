require "rails_helper"

RSpec.describe Ai::SuggestionApplier do
  it "creates a task and logs an AI task event" do
    workspace = create(:workspace, settings: { "ai" => { "enabled" => true } })
    user = create(:user)
    customer = create(:customer, workspace: workspace)
    run = create(:ai_run, workspace: workspace, actor: user)
    suggestion = create(
      :ai_suggestion,
      workspace: workspace,
      ai_run: run,
      subject: customer,
      proposed_payload_jsonb: {
        "title" => "Follow up with #{customer.display_name}",
        "description" => "Confirm missing details.",
        "priority" => "high",
        "subject_type" => "Customer",
        "subject_id" => customer.id
      }
    )

    task = described_class.call(suggestion: suggestion, reviewer: user)

    expect(task).to be_a(Task)
    expect(task.source).to eq("ai_suggested")
    expect(task.subject).to eq(customer)
    expect(suggestion.reload).to be_applied
    expect(workspace.events.where(event_type: "ai_task_created").count).to eq(1)
  end

  it "blocks operational event promotion outside the whitelist" do
    workspace = create(:workspace, settings: { "ai" => { "enabled" => true, "event_authority_mode" => "signal_only" } })
    user = create(:user)
    run = create(:ai_run, workspace: workspace, actor: user)
    suggestion = create(
      :ai_suggestion,
      workspace: workspace,
      ai_run: run,
      suggestion_type: "event",
      proposed_payload_jsonb: { "event_type" => "invoice_overdue", "summary" => "Invoice is overdue." }
    )

    expect do
      described_class.call(suggestion: suggestion, reviewer: user)
    end.to raise_error(ArgumentError, "event type is not allowed for AI promotion")

    expect(suggestion.reload).to be_failed
  end
end
