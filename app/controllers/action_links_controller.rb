class ActionLinksController < ApplicationController
  before_action :set_action_link
  before_action :throttle_action_link_access!

  def show
    @policy_acknowledgment = policy_acknowledgment_subject
    @signature_values = default_signature_values
    @action_link.expire_if_needed!

    if @action_link.available_for_completion?
      @action_link.mark_viewed!(ip_address: request.remote_ip, user_agent: request.user_agent)
      log_access!("allowed")
      return
    end

    log_access!(current_access_outcome)
  end

  def complete
    @policy_acknowledgment = policy_acknowledgment_subject
    @signature_values = default_signature_values.merge(policy_signature_params.to_h)
    @action_link.expire_if_needed!

    unless @action_link.available_for_completion?
      status = @action_link.past_expiry? ? :gone : :unprocessable_content
      log_access!(current_access_outcome)
      return render :show, status: status
    end

    if @policy_acknowledgment.present?
      @signature_errors = []
      @signature_errors << "Signer name can't be blank." if @signature_values["signer_name"].blank?
      @signature_errors << "Terms must be accepted before the action is recorded." unless ActiveModel::Type::Boolean.new.cast(@signature_values["accept_terms"])

      log_access!("allowed") if @signature_errors.any?
      return render :show, status: :unprocessable_content if @signature_errors.any?
    end

    ActionLinks::Completer.call(
      action_link: @action_link,
      completion_params: @signature_values.merge(
        ip_address: request.remote_ip,
        user_agent: request.user_agent
      )
    )
    log_access!("completed")
    redirect_to action_link_path(@action_link.token), notice: "Action recorded."
  end

  private

  def set_action_link
    @action_link = ActionLink.lookup!(params[:token])
  end

  def policy_acknowledgment_subject
    @action_link.subject if @action_link.subject.is_a?(PolicyAcknowledgment)
  end

  def default_signature_values
    {
      "signer_name" => "",
      "signer_email" => @action_link.sent_to.to_s,
      "accept_terms" => "0"
    }
  end

  def policy_signature_params
    return ActionController::Parameters.new.permit if params[:policy_acknowledgment].blank?

    params.require(:policy_acknowledgment).permit(:signer_name, :signer_email, :accept_terms)
  end

  def throttle_action_link_access!
    return unless @action_link.throttled_for?(request.remote_ip)

    @policy_acknowledgment = policy_acknowledgment_subject
    @signature_values = default_signature_values.merge(policy_signature_params.to_h)
    @throttle_error = "Too many attempts from this network. Wait a few minutes before reopening the link."
    log_access!("throttled")
    render :show, status: :too_many_requests
  end

  def log_access!(outcome)
    @action_link.access_logs.create!(
      request_kind: action_name == "show" ? :view : :complete,
      outcome: outcome,
      ip_address: request.remote_ip,
      user_agent: request.user_agent,
      accessed_at: Time.current
    )
  end

  def current_access_outcome
    return "revoked" if @action_link.revoked?
    return "expired" if @action_link.expired? || @action_link.past_expiry?
    return "completed" if @action_link.completed?

    "allowed"
  end
end
