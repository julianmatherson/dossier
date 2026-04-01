require "rails_helper"

RSpec.describe "Security configuration" do
  it "uses hardened session cookie defaults" do
    session_options = Rails.application.config.session_options

    expect(session_options[:key]).to eq("_dossier_session")
    expect(session_options[:httponly]).to eq(true)
    expect(session_options[:same_site]).to eq(:lax)
    expect(session_options[:secure]).to eq(Rails.env.production?)
  end
end
