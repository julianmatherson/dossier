require "rails_helper"

RSpec.describe CaseRecord, type: :model do
  it "declares typed attributes for expanded intake fields" do
    case_record = described_class.new

    expect(described_class.type_for_attribute("case_type")).to be_present
    expect(described_class.type_for_attribute("outcome")).to be_present
    expect(described_class.type_for_attribute("due_at")).to be_present
    expect(case_record.case_type).to eq("general")
    expect(case_record.outcome).to eq("pending")
  end

  it "defaults evidence requirements to an array-backed attribute" do
    case_record = described_class.new

    expect(case_record.evidence_requirements_jsonb).to eq([])
  end
end
