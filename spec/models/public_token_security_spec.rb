require "rails_helper"

RSpec.describe "Public token security", type: :model do
  it "generates a secure token for action links when one is missing" do
    action_link = create(:action_link, token: nil)

    expect(action_link.token).to be_present
    expect(action_link.token.length).to be >= 24
  end

  it "generates a secure token for testimonial requests when one is missing" do
    request_record = create(:testimonial_request, token: nil)

    expect(request_record.token).to be_present
    expect(request_record.token.length).to be >= 24
  end
end
