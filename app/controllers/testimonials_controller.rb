class TestimonialsController < AuthenticatedController
  require_workspace_permission :testimonials

  before_action :set_testimonial, only: [ :show, :edit, :update, :destroy ]

  def index
    @testimonials = current_workspace.testimonials.includes(:customer).order(submitted_at: :desc)
    @requests = current_workspace.testimonial_requests.includes(:customer).order(created_at: :desc)
  end

  def show
  end

  def edit
  end

  def update
    if @testimonial.update(testimonial_params)
      record_audit!(auditable: @testimonial, action: "testimonial_updated", changes: @testimonial.saved_changes) if @testimonial.saved_changes.present?
      redirect_to workspace_testimonial_path(workspace_slug: current_workspace.slug, id: @testimonial), notice: "Testimonial updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    snapshot = @testimonial.attributes
    @testimonial.destroy!
    record_audit!(auditable: @testimonial, action: "testimonial_deleted", changes: snapshot)
    redirect_to workspace_testimonials_path(workspace_slug: current_workspace.slug), notice: "Testimonial deleted."
  end

  private

  def set_testimonial
    @testimonial = current_workspace.testimonials.includes(:customer, :testimonial_request).find(params[:id])
  end

  def testimonial_params
    params.require(:testimonial).permit(:media_type, :quote_text, :video_url, :permission_status, :status, :tag_list)
  end
end
