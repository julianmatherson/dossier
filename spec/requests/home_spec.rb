require "rails_helper"

RSpec.describe "Home", type: :request do
  it "renders the marketing homepage" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Protect your payments and your side of the story.")
    expect(response.body).to include("Start protecting your work")
    expect(response.body).to include("Proof Vault")
    expect(response.body).to include("Accessible pricing for people who actually feel the loss.")
  end
end
