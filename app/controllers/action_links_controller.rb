class ActionLinksController < ApplicationController
  before_action :set_action_link

  def show
    @policy_acknowledgment = policy_acknowledgment_subject
    @signature_values = default_signature_values
    return unless @action_link.available_for_completion?

    if @action_link.pending?
      @action_link.update_columns(status: "viewed", last_accessed_at: Time.current)
    else
      @action_link.update_columns(last_accessed_at: Time.current)
    end
  end

  def complete
    @policy_acknowledgment = policy_acknowledgment_subject
    @signature_values = default_signature_values.merge(policy_signature_params.to_h)

    unless @action_link.available_for_completion?
      status = @action_link.past_expiry? ? :gone : :unprocessable_content
      return render :show, status: status
    end

    if @policy_acknowledgment.present?
      @signature_errors = []
      @signature_errors << "Signer name can't be blank." if @signature_values["signer_name"].blank?
      @signature_errors << "Terms must be accepted before the action is recorded." unless ActiveModel::Type::Boolean.new.cast(@signature_values["accept_terms"])

      return render :show, status: :unprocessable_content if @signature_errors.any?
    end

    ActionLinks::Completer.call(
      action_link: @action_link,
      completion_params: @signature_values.merge(
        ip_address: request.remote_ip,
        user_agent: request.user_agent
      )
    )
    redirect_to action_link_path(@action_link.token), notice: "Action recorded."
  end

  private

  def set_action_link
    @action_link = ActionLink.find_by!(token: params[:token])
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
end
