require "rails_helper"

RSpec.describe Ai::ContextBuilder do
  it "redacts customer and policy freeform fields in redacted mode" do
    workspace = create(:workspace, settings: { "ai" => { "enabled" => true, "redaction_mode" => "redacted" } })
    customer = create(:customer, workspace: workspace, email: "client@example.com", phone: "312-555-1000", notes: "Sensitive notes")
    policy = create(:policy_template, workspace: workspace, body: "Private policy body")

    payload = described_class.call(workspace: workspace, source: customer)

    expect(payload.dig("source", "email")).to eq("c***@example.com")
    expect(payload.dig("source", "phone")).to eq("***-***-1000")
    expect(payload.dig("source", "notes")).to eq("[redacted freeform text]")
    expect(described_class.call(workspace: workspace, source: policy).dig("source", "body")).to eq("[redacted freeform text]")
  end

  it "returns full values in full_context mode" do
    workspace = create(:workspace, settings: { "ai" => { "enabled" => true, "redaction_mode" => "full_context" } })
    customer = create(:customer, workspace: workspace, email: "client@example.com", phone: "312-555-1000", notes: "Sensitive notes")

    payload = described_class.call(workspace: workspace, source: customer)

    expect(payload.dig("source", "email")).to eq("client@example.com")
    expect(payload.dig("source", "notes")).to eq("Sensitive notes")
  end
end
