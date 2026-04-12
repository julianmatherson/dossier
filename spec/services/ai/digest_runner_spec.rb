require "rails_helper"

RSpec.describe Ai::DigestRunner do
  it "creates digest suggestions through the fake provider" do
    workspace = create(:workspace, settings: { "ai" => { "enabled" => true, "provider_key" => "fake" } })
    actor = create(:user)
    message = create(:customer, workspace: workspace)

    run = described_class.call(
      workspace: workspace,
      actor: actor,
      source: message,
      input_text: "Customer mentioned an overdue invoice and wants a follow-up task."
    )

    expect(run).to be_completed
    expect(workspace.ai_suggestions.last).to be_digest
    expect(workspace.events.where(event_type: "ai_digest_completed").count).to eq(1)
  end
end
