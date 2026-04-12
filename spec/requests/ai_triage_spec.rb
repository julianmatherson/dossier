require "rails_helper"

RSpec.describe "AI triage", type: :request do
  include ActiveJob::TestHelper

  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account, settings: { "ai" => { "enabled" => true } }) }
  let(:role) { create(:role, account: account, permissions_jsonb: { all: true }) }
  let(:user) { create(:user) }
  let!(:membership) { create(:membership, user: user, account: account, workspace: workspace, role: role) }

  before do
    sign_in user
    ActiveJob::Base.queue_adapter = :test
  end

  it "shows the triage page and queues a run" do
    get workspace_ai_triage_path(workspace_slug: workspace.slug)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("AI triage")

    expect do
      post run_workspace_ai_triage_path(workspace_slug: workspace.slug)
    end.to have_enqueued_job(Ai::TriageJob)
  end

  it "approves and dismisses suggestions" do
    suggestion = create(:ai_suggestion, workspace: workspace, ai_run: create(:ai_run, workspace: workspace, actor: user), subject: create(:customer, workspace: workspace))

    patch approve_workspace_ai_suggestion_path(workspace_slug: workspace.slug, id: suggestion)
    expect(response).to redirect_to(workspace_ai_triage_path(workspace_slug: workspace.slug))
    expect(suggestion.reload).to be_applied

    dismissed = create(:ai_suggestion, workspace: workspace, ai_run: create(:ai_run, workspace: workspace, actor: user))
    patch dismiss_workspace_ai_suggestion_path(workspace_slug: workspace.slug, id: dismissed)
    expect(dismissed.reload).to be_dismissed
  end
end
