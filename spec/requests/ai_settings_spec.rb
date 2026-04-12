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
        provider_key: "openai",
        model_name: "gpt-test",
        prompt_version: "triage-v2",
        redaction_mode: "metadata_only",
        auto_create_task_threshold: "0.91",
        event_authority_mode: "signal_only",
        event_whitelist: [ "invoice_overdue" ],
        detectors: {
          "stale_job_follow_up" => { "enabled" => "1", "automation" => "auto_task" }
        }
      },
      ai_provider_credential: {
        api_key: "sk-user-secret-1234"
      }
    }

    expect(response).to redirect_to(edit_workspace_settings_ai_path(workspace_slug: workspace.slug))
    expect(workspace.reload.ai_settings["enabled"]).to eq(true)
    expect(workspace.ai_settings["provider_key"]).to eq("openai")
    expect(workspace.ai_settings["redaction_mode"]).to eq("metadata_only")
    expect(workspace.ai_provider_credential.api_key).to eq("sk-user-secret-1234")
    expect(workspace.settings.to_s).not_to include("sk-user-secret-1234")
  end

  it "lets privileged users configure a local ai endpoint" do
    sign_in owner

    patch workspace_settings_ai_path(workspace_slug: workspace.slug), params: {
      ai_settings: {
        enabled: "1",
        provider_key: "local_openai",
        model_name: "llama3.1",
        prompt_version: "triage-v2",
        redaction_mode: "redacted",
        auto_create_task_threshold: "0.91",
        event_authority_mode: "signal_only",
        event_whitelist: [],
        detectors: {}
      },
      ai_provider_credential: {
        local_endpoint: "http://127.0.0.1:1234/v1"
      }
    }

    expect(response).to redirect_to(edit_workspace_settings_ai_path(workspace_slug: workspace.slug))
    expect(workspace.reload.ai_settings["provider_key"]).to eq("local_openai")
    expect(workspace.ai_provider_credential.local_endpoint).to eq("http://127.0.0.1:1234/v1")
  end

  it "rejects enabled hosted ai without a user-provided key" do
    sign_in owner

    patch workspace_settings_ai_path(workspace_slug: workspace.slug), params: {
      ai_settings: {
        enabled: "1",
        provider_key: "openai",
        model_name: "gpt-test",
        prompt_version: "triage-v2",
        redaction_mode: "metadata_only",
        auto_create_task_threshold: "0.91",
        event_authority_mode: "signal_only",
        event_whitelist: [],
        detectors: {}
      },
      ai_provider_credential: {
        api_key: ""
      }
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Api key is required for the selected provider")
  end

  it "blocks non-privileged users from the settings page" do
    sign_in operator

    get edit_workspace_settings_ai_path(workspace_slug: workspace.slug)

    expect(response).to redirect_to(dashboard_path)
    expect(flash[:alert]).to eq("That area is limited to privileged platform and workspace owners.")
  end
end
