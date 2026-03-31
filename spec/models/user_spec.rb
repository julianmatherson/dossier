require "rails_helper"

RSpec.describe User, type: :model do
  it "is valid with the factory defaults" do
    expect(build(:user)).to be_valid
  end

  it "builds a full name from first and last name" do
    user = build(:user, first_name: "Rae", last_name: "Miller")

    expect(user.full_name).to eq("Rae Miller")
  end
end
