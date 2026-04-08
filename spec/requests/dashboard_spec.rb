require "rails_helper"

RSpec.describe "Dashboard", type: :request do
  def supplemental_metric_map(html)
    Nokogiri::HTML.parse(html).css(".dashboard-orb").each_with_object({}) do |metric_node, metrics|
      metrics[metric_node.at_css(".dashboard-orb__label")&.text&.strip] = metric_node.at_css("strong")&.text&.strip
    end
  end

  it "renders for a signed-in workspace user" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    role = create(:role, account: account)
    user = create(:user)
    create(:membership, user: user, account: account, workspace: workspace, role: role)

    sign_in user
    get dashboard_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(workspace.name)
    expect(response.body).to include("app-topbar")
    expect(response.body).to include("Page guide")
    expect(response.body).to include("Sign out")
    expect(response.body).not_to include("Signed in as")
    expect(response.body).to include("app-topbar__brand")
    expect(response.body).to include("app-topbar__workspace")
    expect(response.body).not_to include("app-sidebar__workspace")
    expect(response.body).to include("Active team")
    expect(response.body).to include("Proof on hand")
    expect(response.body).to include("Requests live")
    expect(response.body).to include("Collected")
    expect(response.body).to include("dashboard-signal__track-fill")
    expect(response.body).not_to include("--signal-fill")
    expect(response.body).to include("Customer records")
    expect(response.body).to include("Counts customer contacts and client organizations currently stored in this workspace and visible to your role.")
    expect(response.body).to include("Appointment load")
    expect(response.body).to include("Compares future appointments against the other live dashboard signals.")
    expect(response.body).to include("Collected revenue")
    expect(response.body).to include("Adds up successful payments recorded in this workspace.")
  end

  it "hides restricted supplemental metrics for limited roles" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    role = create(:role, :operator_permissions, account: account)
    user = create(:user)
    create(:membership, user: user, account: account, workspace: workspace, role: role)

    sign_in user
    get dashboard_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Active team")
    expect(response.body).not_to include("Proof on hand")
    expect(response.body).not_to include("Requests live")
    expect(response.body).not_to include("Collected")
    expect(response.body).not_to include("Cases open")
  end

  it "blocks suspended memberships from the authenticated shell" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    role = create(:role, account: account)
    user = create(:user)
    create(:membership, user: user, account: account, workspace: workspace, role: role, status: "suspended")

    sign_in user
    get dashboard_path

    expect(response).to redirect_to(root_path)
    expect(flash[:alert]).to eq("Your account is not assigned to an active workspace.")
  end

  it "shows case, policy, and at-risk invoice metrics for a role with billing and case access" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    role = create(
      :role,
      account: account,
      permissions_jsonb: {
        customers: true,
        jobs: true,
        appointments: true,
        invoices: true,
        recovery: true,
        cases: true,
        policies: true
      }
    )
    user = create(:user)
    create(:membership, user: user, account: account, workspace: workspace, role: role)

    customer = create(:customer, workspace: workspace, created_by: user)
    job = create(:job, workspace: workspace, customer: customer, owner: user)
    overdue_invoice = create(:invoice, workspace: workspace, customer: customer, job: job, number: "INV-9001", status: "overdue")
    _uncollectible_invoice = create(:invoice, workspace: workspace, customer: customer, job: job, number: "INV-9002", status: "uncollectible")
    _paid_invoice = create(:invoice, workspace: workspace, customer: customer, job: job, number: "INV-9003", status: "paid")

    create(:case_record, workspace: workspace, customer: customer, job: job, opened_by: user, assignee: user, status: "open", title: "Deposit dispute")
    create(:case_record, workspace: workspace, customer: customer, job: job, opened_by: user, assignee: user, status: "in_review", title: "Scope change review")
    create(:case_record, workspace: workspace, customer: customer, job: job, opened_by: user, assignee: user, status: "closed", title: "Closed issue")

    policy_template = create(:policy_template, workspace: workspace, name: "Deposit terms")
    create(:policy_acknowledgment, workspace: workspace, policy_template: policy_template, customer: customer, status: "acknowledged")
    create(:policy_acknowledgment, workspace: workspace, policy_template: policy_template, customer: customer, status: "pending", acknowledged_at: nil, signer_name: nil, signer_email: nil)

    create(:action_link, workspace: workspace, subject: overdue_invoice, status: "pending")
    create(:action_link, workspace: workspace, subject: overdue_invoice, status: "viewed")
    create(:action_link, workspace: workspace, subject: overdue_invoice, status: "completed", completed_at: Time.current)

    sign_in user
    get dashboard_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("At risk")
    expect(response.body).to include("INV-9001")
    expect(response.body).to include("INV-9002")

    metrics = supplemental_metric_map(response.body)

    expect(metrics["Active team"]).to eq("1")
    expect(metrics["Collected"]).to eq("$0")
    expect(metrics["Cases open"]).to eq("2")
    expect(metrics["Policies logged"]).to eq("1")
    expect(metrics["Action links live"]).to be_nil
  end

  it "shows live action link counts when policy metrics fit inside the supplemental cards" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    role = create(
      :role,
      account: account,
      permissions_jsonb: {
        customers: true,
        policies: true
      }
    )
    user = create(:user)
    create(:membership, user: user, account: account, workspace: workspace, role: role)

    customer = create(:customer, workspace: workspace, created_by: user)
    policy_template = create(:policy_template, workspace: workspace, name: "Deposit terms")
    create(:policy_acknowledgment, workspace: workspace, policy_template: policy_template, customer: customer, status: "acknowledged")
    create(:action_link, workspace: workspace, subject: customer, status: "pending")
    create(:action_link, workspace: workspace, subject: customer, status: "viewed")
    create(:action_link, workspace: workspace, subject: customer, status: "revoked", revoked_at: Time.current)

    sign_in user
    get dashboard_path

    expect(response).to have_http_status(:ok)

    metrics = supplemental_metric_map(response.body)

    expect(metrics["Active team"]).to eq("1")
    expect(metrics["Policies logged"]).to eq("1")
    expect(metrics["Action links live"]).to eq("2")
  end
end
