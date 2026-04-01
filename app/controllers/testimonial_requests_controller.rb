class TestimonialRequestsController < AuthenticatedController
  require_workspace_permission :testimonials

  before_action :set_testimonial_request, only: [ :show, :edit, :update, :destroy ]

  def show
  end

  def edit
  end

  def update
    if @testimonial_request.update(testimonial_request_params)
      record_audit!(auditable: @testimonial_request, action: "testimonial_request_updated", changes: @testimonial_request.saved_changes) if @testimonial_request.saved_changes.present?
      redirect_to workspace_testimonial_request_path(workspace_slug: current_workspace.slug, id: @testimonial_request), notice: "Request updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    snapshot = @testimonial_request.attributes
    @testimonial_request.destroy!
    record_audit!(auditable: @testimonial_request, action: "testimonial_request_deleted", changes: snapshot)
    redirect_to workspace_testimonials_path(workspace_slug: current_workspace.slug), notice: "Request deleted."
  end

  private

  def set_testimonial_request
    @testimonial_request = current_workspace.testimonial_requests.includes(:customer, :job, :appointment, :testimonial).find(params[:id])
  end

  def testimonial_request_params
    params.require(:testimonial_request).permit(:customer_id, :job_id, :appointment_id, :delivery_channel, :status, :requested_at, :completed_at, :expires_at)
  end
end
