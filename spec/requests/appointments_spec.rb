require "rails_helper"

RSpec.describe "Appointments", type: :request do
  def setup_workspace
    account = create(:account)
    workspace = create(:workspace, account: account)
    role = create(:role, account: account)
    user = create(:user)
    create(:membership, user: user, account: account, workspace: workspace, role: role)

    customer = create(:customer, workspace: workspace, created_by: user, name: "Harper Lane Homes")
    job = create(:job, workspace: workspace, customer: customer, owner: user, title: "Luxury listing photo package")

    [ user, workspace, customer, job ]
  end

  it "renders the appointments calendar with modal calendar actions" do
    user, workspace, customer, job = setup_workspace

    create(
      :appointment,
      workspace: workspace,
      customer: customer,
      job: job,
      assigned_user: user,
      starts_at: 2.days.from_now.change(hour: 11, min: 0),
      status: "confirmed"
    )

    create(
      :appointment,
      workspace: workspace,
      customer: customer,
      job: job,
      assigned_user: user,
      starts_at: 1.day.ago.change(hour: 9, min: 0),
      status: "completed"
    )

    sign_in user
    get workspace_appointments_path(workspace_slug: workspace.slug)

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Calendar view")
    expect(response.body).to include("Six-week schedule")
    expect(response.body).to include("Harper Lane Homes")
    expect(response.body).to include("Luxury listing photo package")
    expect(response.body).to include("Follow-up snapshot")
    expect(response.body).to include("appointments-hero")
    expect(response.body).to include('data-turbo-frame="modal"')
    expect(response.body).to include("Open day")
  end

  it "renders the new appointment form inside the modal frame for calendar clicks" do
    user, workspace, = setup_workspace

    sign_in user
    get new_workspace_appointment_path(workspace_slug: workspace.slug, starts_at: "2026-04-03T09:00"), headers: { "Turbo-Frame" => "modal" }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('<turbo-frame id="modal">')
    expect(response.body).to include("Schedule appointment")
    expect(response.body).to include("Create appointment")
  end

  it "renders the appointment detail view inside the modal frame" do
    user, workspace, customer, job = setup_workspace
    appointment = create(
      :appointment,
      workspace: workspace,
      customer: customer,
      job: job,
      assigned_user: user,
      starts_at: 2.days.from_now.change(hour: 11, min: 0),
      location: "123 Main St",
      status: "confirmed",
      notes: "Gate code is 1144."
    )

    sign_in user
    get workspace_appointment_path(workspace_slug: workspace.slug, id: appointment), headers: { "Turbo-Frame" => "modal" }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('<turbo-frame id="modal">')
    expect(response.body).to include("Harper Lane Homes")
    expect(response.body).to include("123 Main St")
    expect(response.body).to include("Gate code is 1144.")
    expect(response.body).not_to include("Scheduled appointment")
  end
end
