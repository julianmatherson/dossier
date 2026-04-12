require "rails_helper"

RSpec.describe Ai::Providers::OpenAi do
  let(:context) { { "workspace" => { "name" => "Northline" } } }
  let(:response_body) do
    JSON.generate(
      "choices" => [
        {
          "message" => {
            "content" => JSON.generate("suggestions" => [ { "title" => "Review overdue invoice" } ])
          }
        }
      ]
    )
  end
  let(:success_response) do
    instance_double(
      Net::HTTPOK,
      body: response_body
    ).tap do |response|
      allow(response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(true)
    end
  end
  let(:http) { instance_double(Net::HTTP, request: success_response) }

  it "uses plain http for local endpoints and appends the chat completions path" do
    allow(Net::HTTP).to receive(:new).with("127.0.0.1", 1234).and_return(http)
    expect(http).to receive(:use_ssl=).with(false)
    expect(http).to receive(:request) do |request|
      expect(request.path).to eq("/v1/chat/completions")
      expect(request["Authorization"]).to be_nil
      success_response
    end

    result = described_class.new(
      model_name: "llama3.1",
      endpoint: "http://127.0.0.1:1234/v1",
      require_api_key: false,
      provider_label: "Local AI"
    ).generate(run_type: "digest", context: context, instructions: "Digest this.")

    expect(result.fetch("suggestions").first.fetch("title")).to eq("Review overdue invoice")
  end

  it "uses ssl and auth headers for hosted openai requests" do
    allow(Net::HTTP).to receive(:new).with("api.openai.com", 443).and_return(http)
    expect(http).to receive(:use_ssl=).with(true)
    expect(http).to receive(:request) do |request|
      expect(request.path).to eq("/v1/chat/completions")
      expect(request["Authorization"]).to eq("Bearer sk-user-secret-1234")
      success_response
    end

    described_class.new(
      model_name: "gpt-test",
      api_key: "sk-user-secret-1234"
    ).generate(run_type: "digest", context: context, instructions: "Digest this.")
  end
end
