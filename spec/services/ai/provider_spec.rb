require "rails_helper"

RSpec.describe Ai::Provider do
  let(:context) { { "workspace" => { "name" => "Northline" } } }

  it "uses the workspace api key for the hosted provider" do
    workspace = create(:workspace, settings: { "ai" => { "provider_key" => "openai", "model_name" => "gpt-test", "enabled" => true } })
    create(:ai_provider_credential, workspace: workspace, api_key_value: "sk-user-secret-1234")
    provider = instance_double(Ai::Providers::OpenAi, generate: { "suggestions" => [] })

    expect(Ai::Providers::OpenAi).to receive(:new).with(hash_including(model_name: "gpt-test", api_key: "sk-user-secret-1234")).and_return(provider)

    described_class.generate(workspace: workspace, run_type: "digest", context: context, instructions: "Digest this.")
  end

  it "uses the local endpoint without an api key for local ai" do
    workspace = create(:workspace, settings: { "ai" => { "provider_key" => "local_openai", "model_name" => "llama3.1", "enabled" => true } })
    create(:ai_provider_credential, workspace: workspace, local_endpoint: "http://127.0.0.1:1234/v1")
    provider = instance_double(Ai::Providers::OpenAi, generate: { "suggestions" => [] })

    expect(Ai::Providers::OpenAi).to receive(:new).with(hash_including(model_name: "llama3.1", endpoint: "http://127.0.0.1:1234/v1", require_api_key: false)).and_return(provider)

    described_class.generate(workspace: workspace, run_type: "digest", context: context, instructions: "Digest this.")
  end
end
