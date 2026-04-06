require "rails_helper"

RSpec.describe "Pricing", type: :request do
  it "renders the pricing page" do
    get pricing_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Simple pricing for cleaner records and safer payments.")
    expect(response.body).to include("Solo")
    expect(response.body).to include("Pro")
    expect(response.body).to include("Optional recovery-aligned pricing")
  end
end
