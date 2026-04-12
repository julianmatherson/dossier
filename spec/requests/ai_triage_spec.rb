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

  it "shows attached source context for source-backed digest entry points" do
    case_record = create(:case_record, workspace: workspace, title: "Chargeback response packet")

    get workspace_ai_triage_path(workspace_slug: workspace.slug, source_type: "CaseRecord", source_id: case_record.id)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Attached context")
    expect(response.body).to include("Chargeback response packet")
  end

  it "queues a digest from pasted text" do
    expect do
      post digest_workspace_ai_triage_path(workspace_slug: workspace.slug), params: {
        digest_request: {
          input_text: "Customer asked for an invoice review and a follow-up task."
        }
      }
    end.to have_enqueued_job(Ai::DigestJob)

    expect(response).to redirect_to(workspace_ai_triage_path(workspace_slug: workspace.slug))
  end

  it "queues a digest for an attached record without pasted text" do
    case_record = create(:case_record, workspace: workspace)

    expect do
      post digest_workspace_ai_triage_path(workspace_slug: workspace.slug), params: {
        digest_request: {
          source_type: "CaseRecord",
          source_id: case_record.id
        }
      }
    end.to have_enqueued_job(Ai::DigestJob)
  end

  it "rejects an empty digest request" do
    expect do
      post digest_workspace_ai_triage_path(workspace_slug: workspace.slug), params: {
        digest_request: {
          input_text: "   "
        }
      }
    end.not_to have_enqueued_job(Ai::DigestJob)

    expect(response).to redirect_to(workspace_ai_triage_path(workspace_slug: workspace.slug))

    follow_redirect!
    expect(response.body).to include("Paste notes or attach a record before running a digest.")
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
