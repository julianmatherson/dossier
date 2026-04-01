require "rails_helper"

RSpec.describe "Security headers", type: :request do
  it "sends a content security policy header" do
    get root_path

    expect(response).to have_http_status(:ok)
    expect(response.headers["Content-Security-Policy"]).to include("default-src 'self'")
    expect(response.headers["Content-Security-Policy"]).to include("object-src 'none'")
    expect(response.headers["Content-Security-Policy"]).to include("frame-ancestors 'none'")
    expect(response.headers["Content-Security-Policy"]).to include("form-action 'self'")
  end
end
