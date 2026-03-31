class TestimonialsController < AuthenticatedController
  def index
    @testimonials = current_workspace.testimonials.includes(:customer).order(submitted_at: :desc)
    @requests = current_workspace.testimonial_requests.includes(:customer).order(created_at: :desc)
  end
end
