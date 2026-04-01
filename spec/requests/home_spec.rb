require "rails_helper"

RSpec.describe "Home", type: :request do
  it "renders the marketing homepage" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("The operating record for approvals, deposits, delivery, and recovery.")
    expect(response.body).to include("Start your workspace")
  end
end
