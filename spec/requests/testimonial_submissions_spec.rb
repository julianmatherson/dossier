require "rails_helper"

RSpec.describe "Testimonial submissions", type: :request do
  it "rejects expired testimonial request links" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    customer = create(:customer, workspace: workspace)
    job = create(:job, workspace: workspace, customer: customer)
    appointment = create(:appointment, workspace: workspace, customer: customer, job: job)
    request_record = create(
      :testimonial_request,
      workspace: workspace,
      customer: customer,
      job: job,
      appointment: appointment,
      expires_at: 1.day.ago
    )

    get testimonial_submission_path(request_record.token)

    expect(response).to have_http_status(:gone)
    expect(response.body).to include("Submission link expired")

    expect do
      post testimonial_submission_path(request_record.token), params: {
        testimonial: {
          media_type: "text",
          permission_status: "approved",
          quote_text: "Still great work",
          video_url: ""
        }
      }
    end.not_to change(Testimonial, :count)

    expect(response).to have_http_status(:gone)
    expect(response.body).to include("Submission link expired")
  end

  it "prevents overwriting an already-recorded testimonial" do
    account = create(:account)
    workspace = create(:workspace, account: account)
    customer = create(:customer, workspace: workspace)
    job = create(:job, workspace: workspace, customer: customer)
    appointment = create(:appointment, workspace: workspace, customer: customer, job: job)
    request_record = create(
      :testimonial_request,
      workspace: workspace,
      customer: customer,
      job: job,
      appointment: appointment,
      status: "submitted"
    )
    testimonial = create(
      :testimonial,
      workspace: workspace,
      customer: customer,
      testimonial_request: request_record,
      quote_text: "Original proof"
    )

    post testimonial_submission_path(request_record.token), params: {
      testimonial: {
        media_type: "text",
        permission_status: "restricted",
        quote_text: "Overwritten proof",
        video_url: "https://example.com/changed"
      }
    }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Testimonial already recorded")
    expect(testimonial.reload.quote_text).to eq("Original proof")
    expect(testimonial.permission_status).to eq("approved")
    expect(testimonial.video_url).to be_blank
  end
end
