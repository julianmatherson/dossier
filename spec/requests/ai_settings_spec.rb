require "rails_helper"

RSpec.describe "AI settings", type: :request do
  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:owner_role) { create(:role, account: account, key: "owner", permissions_jsonb: { all: true }) }
  let(:ai_role) { create(:role, :ai_assist_permissions, account: account) }
  let(:owner) { create(:user) }
  let(:operator) { create(:user) }

  before do
    create(:membership, user: owner, account: account, workspace: workspace, role: owner_role)
    create(:membership, user: operator, account: account, workspace: workspace, role: ai_role)
  end

  it "lets privileged users update settings" do
    sign_in owner

    patch workspace_settings_ai_path(workspace_slug: workspace.slug), params: {
      ai_settings: {
        enabled: "1",
        provider_key: "fake",
        model_name: "dossier-fake-v1",
        prompt_version: "triage-v2",
        redaction_mode: "metadata_only",
        auto_create_task_threshold: "0.91",
        event_authority_mode: "signal_only",
        event_whitelist: [ "invoice_overdue" ],
        detectors: {
          "stale_job_follow_up" => { "enabled" => "1", "automation" => "auto_task" }
        }
      }
    }

    expect(response).to redirect_to(edit_workspace_settings_ai_path(workspace_slug: workspace.slug))
    expect(workspace.reload.ai_settings["enabled"]).to eq(true)
    expect(workspace.ai_settings["redaction_mode"]).to eq("metadata_only")
  end

  it "blocks non-privileged users from the settings page" do
    sign_in operator

    get edit_workspace_settings_ai_path(workspace_slug: workspace.slug)

    expect(response).to redirect_to(dashboard_path)
    expect(flash[:alert]).to eq("That area is limited to privileged platform and workspace owners.")
  end
end
