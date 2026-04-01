class TestimonialSubmissionsController < ApplicationController
  before_action :set_request

  def show
    if @testimonial_request.past_expiry?
      @submission_state = :expired
      @testimonial = @testimonial_request.testimonial || build_testimonial
      return render :show, status: :gone
    end

    if !@testimonial_request.accepting_submission?
      @submission_state = :submitted
      @testimonial = @testimonial_request.testimonial
      return
    end

    @submission_state = :open
    @testimonial = @testimonial_request.testimonial || build_testimonial
  end

  def create
    if @testimonial_request.past_expiry?
      @submission_state = :expired
      @testimonial = @testimonial_request.testimonial || build_testimonial
      return render :show, status: :gone
    end

    unless @testimonial_request.accepting_submission?
      @submission_state = :submitted
      @testimonial = @testimonial_request.testimonial
      return render :show, status: :unprocessable_content
    end

    @submission_state = :open
    @testimonial = @testimonial_request.testimonial || build_testimonial
    @testimonial.assign_attributes(testimonial_params.merge(submitted_at: Time.current, status: "submitted"))

    if @testimonial.save
      @testimonial_request.update!(status: "submitted", completed_at: Time.current)
      EventWriter.call(
        workspace: @testimonial_request.workspace,
        event_type: "testimonial_received",
        subject: @testimonial,
        channel: "customer_portal",
        payload: { summary: "Testimonial received from #{@testimonial_request.customer.display_name}." }
      )
      redirect_to testimonial_submission_path(@testimonial_request.token), notice: "Thanks. Your testimonial is recorded."
    else
      render :show, status: :unprocessable_entity
    end
  end

  private

  def set_request
    @testimonial_request = TestimonialRequest.find_by!(token: params[:token])
  end

  def build_testimonial
    @testimonial_request.build_testimonial(
      workspace: @testimonial_request.workspace,
      customer: @testimonial_request.customer
    )
  end

  def testimonial_params
    params.require(:testimonial).permit(:media_type, :quote_text, :video_url, :permission_status)
  end
end
