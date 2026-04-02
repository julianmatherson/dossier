require "rails_helper"

RSpec.describe Invoice, type: :model do
  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:customer) { create(:customer, workspace: workspace) }
  let(:job) { create(:job, workspace: workspace, customer: customer) }

  it "assigns the next invoice number when one is blank" do
    create(:invoice, workspace: workspace, customer: customer, job: job, number: "INV-0001")

    invoice = build(:invoice, workspace: workspace, customer: customer, job: job, number: nil)

    invoice.validate

    expect(invoice.number).to eq("INV-0002")
  end

  it "captures the latest matching acknowledged policies for the invoice job" do
    matching_policy = create(:policy_template, workspace: workspace, name: "Deposit terms", version: 2)
    other_policy = create(:policy_template, workspace: workspace, name: "Other job policy")
    matching_appointment = create(:appointment, workspace: workspace, customer: customer, job: job)
    other_job = create(:job, workspace: workspace, customer: customer)
    other_appointment = create(:appointment, workspace: workspace, customer: customer, job: other_job)

    create(
      :policy_acknowledgment,
      workspace: workspace,
      policy_template: matching_policy,
      customer: customer,
      appointment: matching_appointment,
      acknowledged_at: 3.days.ago
    )
    latest_acknowledgment = create(
      :policy_acknowledgment,
      workspace: workspace,
      policy_template: matching_policy,
      customer: customer,
      appointment: matching_appointment,
      acknowledged_at: 1.day.ago
    )
    create(
      :policy_acknowledgment,
      workspace: workspace,
      policy_template: other_policy,
      customer: customer,
      appointment: other_appointment,
      acknowledged_at: 2.days.ago
    )

    invoice = build(:invoice, workspace: workspace, customer: customer, job: job, number: nil)

    invoice.sync_policy_snapshot!

    expect(invoice.policy_snapshot_jsonb.size).to eq(1)
    expect(invoice.policy_snapshot_jsonb.first["name"]).to eq("Deposit terms")
    expect(invoice.policy_snapshot_jsonb.first["acknowledged_at"]).to eq(latest_acknowledgment.acknowledged_at.iso8601)
  end
end
