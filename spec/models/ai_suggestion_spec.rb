require "rails_helper"

RSpec.describe AiSuggestion, type: :model do
  it "allows the same dedupe key once a suggestion is dismissed" do
    workspace = create(:workspace)
    create(:ai_suggestion, workspace: workspace, dedupe_key: "duplicate-key", status: "dismissed")
    suggestion = build(:ai_suggestion, workspace: workspace, dedupe_key: "duplicate-key", status: "pending")

    expect(suggestion).to be_valid
  end

  it "rejects subjects from a different workspace" do
    suggestion = build(:ai_suggestion)
    suggestion.subject = create(:invoice)

    expect(suggestion).not_to be_valid
    expect(suggestion.errors[:subject]).to include("must belong to the same workspace")
  end
end
