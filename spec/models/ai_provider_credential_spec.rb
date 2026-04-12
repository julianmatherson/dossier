require "rails_helper"

RSpec.describe AiProviderCredential, type: :model do
  it "encrypts and decrypts the api key" do
    credential = create(:ai_provider_credential, api_key_value: "sk-user-secret-1234")

    expect(credential.reload.api_key).to eq("sk-user-secret-1234")
    expect(credential.api_key_ciphertext).not_to include("sk-user-secret-1234")
    expect(credential.api_key_last4).to eq("1234")
  end

  it "requires an api key for enabled hosted ai" do
    credential = build(:ai_provider_credential)
    credential.required_enabled = true
    credential.required_provider_key = "openai"

    expect(credential).not_to be_valid
    expect(credential.errors[:api_key]).to include("is required for the selected provider")
  end

  it "requires a local endpoint for enabled local ai" do
    credential = build(:ai_provider_credential)
    credential.required_enabled = true
    credential.required_provider_key = "local_openai"

    expect(credential).not_to be_valid
    expect(credential.errors[:local_endpoint]).to include("is required for local AI")
  end
end
