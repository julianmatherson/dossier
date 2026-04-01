require "rails_helper"

RSpec.describe "Authentication", type: :request do
  describe "GET /users/sign_up" do
    it "renders the richer signup fields" do
      get new_user_registration_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Business name")
      expect(response.body).to include("Workspace name")
    end
  end

  describe "POST /users" do
    it "creates the user with an owner workspace and membership" do
      expect do
        post user_registration_path, params: {
          user: {
            first_name: "Julian",
            last_name: "Case",
            business_name: "Northline Studio",
            workspace_name: "",
            time_zone: "Central Time (US & Canada)",
            email: "julian@example.com",
            password: "password123!",
            password_confirmation: "password123!"
          }
        }
      end.to change(User, :count).by(1)
        .and change(Account, :count).by(1)
        .and change(Workspace, :count).by(1)
        .and change(Membership, :count).by(1)

      user = User.order(:created_at).last
      workspace = Workspace.order(:created_at).last

      expect(user).to be_owner
      expect(workspace.name).to eq("Northline Studio")
      expect(workspace.account.name).to eq("Northline Studio")
      expect(workspace.memberships.last.user).to eq(user)
      expect(response).to redirect_to(dashboard_path)
    end
  end
end
