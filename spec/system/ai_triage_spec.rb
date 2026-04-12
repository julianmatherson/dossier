require "rails_helper"

RSpec.describe "AI triage", type: :system do
  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account, settings: { "ai" => { "enabled" => true } }) }
  let(:role) { create(:role, account: account, permissions_jsonb: { all: true }) }
  let(:user) { create(:user) }

  before do
    driven_by(:rack_test)
    create(:membership, user: user, account: account, workspace: workspace, role: role)
    login_as(user, scope: :user)
  end

  it "shows pending suggestions and recent runs" do
    create(:ai_suggestion, workspace: workspace, ai_run: create(:ai_run, workspace: workspace, actor: user), title: "Review overdue invoice")

    visit workspace_ai_triage_path(workspace_slug: workspace.slug)

    expect(page).to have_content("AI triage")
    expect(page).to have_content("Review overdue invoice")
    expect(page).to have_content("Recent runs")
  end
end
