require "rails_helper"

RSpec.describe "AI triage", type: :system do
  include ActiveJob::TestHelper

  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account, settings: { "ai" => { "enabled" => true } }) }
  let(:role) { create(:role, account: account, permissions_jsonb: { all: true }) }
  let(:user) { create(:user) }

  before do
    driven_by(:rack_test)
    ActiveJob::Base.queue_adapter = :test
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

  it "queues a manual digest from pasted text" do
    visit workspace_ai_triage_path(workspace_slug: workspace.slug)

    fill_in "Paste notes or raw operational text", with: "Customer replied that the invoice is overdue and wants a payment plan."
    click_button "Create digest suggestions"

    expect(page).to have_content("AI digest queued.")
  end
end
