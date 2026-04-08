require "rails_helper"

RSpec.describe "Public token security", type: :model do
  it "generates a secure token for action links when one is missing" do
    action_link = create(:action_link, token: nil)
    encrypted_value = ActionLink.connection.select_value("SELECT delivery_token FROM action_links WHERE id = #{action_link.id}")

    expect(action_link.token).to be_present
    expect(action_link.token.length).to be >= 24
    expect(action_link.lookup_token_digest).to eq(ActionLink.digest_for(action_link.token))
    expect(encrypted_value).not_to eq(action_link.token)
  end

  it "generates a secure token for testimonial requests when one is missing" do
    request_record = create(:testimonial_request, token: nil)

    expect(request_record.token).to be_present
    expect(request_record.token.length).to be >= 24
  end
end
