require "rails_helper"

RSpec.describe "Tasks", type: :request do
  let(:account) { create(:account) }
  let(:workspace) { create(:workspace, account: account) }
  let(:role) { create(:role, :operator_permissions, account: account) }
  let(:user) { create(:user) }
  let!(:membership) { create(:membership, user: user, account: account, workspace: workspace, role: role) }
  let!(:customer) { create(:customer, workspace: workspace, created_by: user, name: "Harper Lane Homes") }
  let!(:job) { create(:job, workspace: workspace, customer: customer, owner: user, title: "Visible job") }
  let!(:invoice) { create(:invoice, workspace: workspace, customer: customer, job: job, number: "INV-3000") }
  let!(:job_task) { create(:task, workspace: workspace, subject: job, title: "Call the client") }
  let!(:invoice_task) { create(:task, workspace: workspace, subject: invoice, title: "Review overdue balance") }

  before do
    sign_in user
  end

  it "filters the queue by subject visibility" do
    get workspace_tasks_path(workspace_slug: workspace.slug)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Call the client")
    expect(response.body).not_to include("Review overdue balance")
  end

  it "allows visible tasks to be completed" do
    patch workspace_task_path(workspace_slug: workspace.slug, id: job_task), params: { task: { status: "completed" } }

    expect(response).to redirect_to(workspace_tasks_path(workspace_slug: workspace.slug))
    expect(job_task.reload).to be_completed
  end
end
