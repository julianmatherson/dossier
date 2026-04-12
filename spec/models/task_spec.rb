require "rails_helper"

RSpec.describe Task, type: :model do
  it "syncs completed_at from status" do
    task = build(:task, status: "completed", completed_at: nil)

    task.validate

    expect(task.completed_at).to be_present
  end

  it "requires the subject to belong to the same workspace" do
    task = build(:task)
    other_workspace_customer = create(:customer)
    task.subject = other_workspace_customer

    expect(task).not_to be_valid
    expect(task.errors[:subject]).to include("must belong to the same workspace")
  end
end
