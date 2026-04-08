require "rails_helper"

RSpec.describe "Authentication", type: :request do
  before do
    ActionMailer::Base.deliveries.clear
  end

  describe "GET /users/sign_up" do
    it "renders the richer signup fields" do
      get new_user_registration_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Business name")
      expect(response.body).to include("Workspace name")
    end
  end

  describe "POST /users" do
    it "creates the user with a workspace owner membership and member-level platform role" do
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

      expect(user).to be_member
      expect(workspace.name).to eq("Northline Studio")
      expect(workspace.account.name).to eq("Northline Studio")
      expect(workspace.memberships.last.user).to eq(user)
      expect(workspace.memberships.last.role.key).to eq("owner")
      expect(response).to redirect_to(dashboard_path)
    end
  end

  describe "POST /users/sign_in" do
    let(:account) { create(:account) }
    let(:workspace) { create(:workspace, account: account) }
    let(:owner_role) { create(:role, account: account, key: "owner", permissions_jsonb: { all: true }) }
    let(:operator_role) { create(:role, :operator_permissions, account: account) }

    it "requires MFA enrollment for workspace owners before opening the app shell" do
      user = create(:user)
      create(:membership, user: user, account: account, workspace: workspace, role: owner_role)

      expect do
        post user_session_path, params: {
          user: {
            email: user.email,
            password: "password123!"
          }
        }
      end.to change(ActionMailer::Base.deliveries, :count).by(1)

      expect(response).to redirect_to(new_user_mfa_challenge_path)
      expect(user.reload.mfa_enabled_at).to be_nil

      code = ActionMailer::Base.deliveries.last.body.encoded[/\b\d{6}\b/]

      post user_mfa_challenge_path, params: { mfa_code: code }

      expect(response).to redirect_to(dashboard_path)
      expect(user.reload.mfa_enabled_at).to be_present
      expect(user.user_sessions.count).to eq(1)
      expect(workspace.audit_entries.where(action: "mfa_enrolled")).to exist
      expect(workspace.audit_entries.where(action: "login")).to exist
    end

    it "locks a privileged account after repeated invalid MFA codes" do
      user = create(:user, email: "owner@example.com")
      create(:membership, user: user, account: account, workspace: workspace, role: owner_role)

      post user_session_path, params: {
        user: {
          email: user.email,
          password: "password123!"
        }
      }

      User::PRIVILEGED_LOCKOUT_THRESHOLD.times do
        post user_mfa_challenge_path, params: { mfa_code: "000000" }
      end

      expect(user.reload).to be_privileged_locked
      expect(response.body).to include("locked")
    end

    it "lets non-privileged members sign in without the MFA challenge" do
      user = create(:user, email: "operator@example.com")
      create(:membership, user: user, account: account, workspace: workspace, role: operator_role)

      post user_session_path, params: {
        user: {
          email: user.email,
          password: "password123!"
        }
      }

      expect(response).to redirect_to(dashboard_path)
      expect(ActionMailer::Base.deliveries).to be_empty
      expect(user.reload.mfa_enabled_at).to be_nil
    end
  end

  describe "ops access" do
    it "blocks workspace members from the Sidekiq UI" do
      user = create(:user)

      sign_in user
      get "/ops/sidekiq"

      expect(response).to have_http_status(:not_found)
    end
  end
end
