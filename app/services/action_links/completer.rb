module ActionLinks
  class Completer
    EVENT_TYPES = {
      "deposit" => "deposit_paid",
      "terms" => "terms_acknowledged",
      "policy_acknowledgment" => "terms_acknowledged",
      "confirmation" => "appointment_confirmed",
      "testimonial" => "testimonial_received"
    }.freeze

    def self.call(...)
      new(...).call
    end

    def initialize(action_link:, actor: nil, occurred_at: Time.current, completion_params: {})
      @action_link = action_link
      @actor = actor
      @occurred_at = occurred_at
      @completion_params = completion_params.to_h.stringify_keys
    end

    def call
      return @action_link if @action_link.completed? || @action_link.past_expiry?

      @action_link.transaction do
        complete_policy_acknowledgment! if policy_acknowledgment?
        @action_link.update!(status: "completed", completed_at: @occurred_at)
        EventWriter.call(
          workspace: @action_link.workspace,
          event_type: EVENT_TYPES.fetch(@action_link.action_type, "customer_approval_received"),
          actor: @actor,
          subject: @action_link.subject || @action_link,
          channel: "action_link",
          occurred_at: @occurred_at,
          payload: event_payload
        )
      end

      @action_link
    end

    private

    def policy_acknowledgment?
      @action_link.subject.is_a?(PolicyAcknowledgment)
    end

    def complete_policy_acknowledgment!
      acknowledgment = @action_link.subject

      acknowledgment.update!(
        status: "acknowledged",
        acknowledged_at: @occurred_at,
        signer_name: @completion_params["signer_name"].presence || acknowledgment.signer_name,
        signer_email: @completion_params["signer_email"].presence || @action_link.sent_to.presence || acknowledgment.signer_email,
        ip_address: @completion_params["ip_address"].presence || acknowledgment.ip_address,
        user_agent: @completion_params["user_agent"].presence || acknowledgment.user_agent
      )
    end

    def event_payload
      payload = {
        action_link_id: @action_link.id,
        action_type: @action_link.action_type,
        sent_to: @action_link.sent_to
      }

      return payload unless policy_acknowledgment?

      acknowledgment = @action_link.subject

      payload.merge(
        policy_template_id: acknowledgment.policy_template_id,
        policy_name: acknowledgment.policy_snapshot["name"],
        policy_version: acknowledgment.policy_snapshot["version"],
        customer_id: acknowledgment.customer_id,
        appointment_id: acknowledgment.appointment_id,
        signer_name: acknowledgment.signer_name,
        signer_email: acknowledgment.signer_email
      ).compact
    end
  end
end
