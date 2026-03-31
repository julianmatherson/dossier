module ActionLinks
  class Completer
    EVENT_TYPES = {
      "deposit" => "deposit_paid",
      "terms" => "terms_acknowledged",
      "confirmation" => "appointment_confirmed",
      "testimonial" => "testimonial_received"
    }.freeze

    def self.call(...)
      new(...).call
    end

    def initialize(action_link:, actor: nil, occurred_at: Time.current)
      @action_link = action_link
      @actor = actor
      @occurred_at = occurred_at
    end

    def call
      return @action_link if @action_link.completed? || @action_link.past_expiry?

      @action_link.transaction do
        @action_link.update!(status: "completed", completed_at: @occurred_at)
        EventWriter.call(
          workspace: @action_link.workspace,
          event_type: EVENT_TYPES.fetch(@action_link.action_type, "customer_approval_received"),
          actor: @actor,
          subject: @action_link.subject || @action_link,
          channel: "action_link",
          occurred_at: @occurred_at,
          payload: {
            action_link_id: @action_link.id,
            action_type: @action_link.action_type,
            sent_to: @action_link.sent_to
          }
        )
      end

      @action_link
    end
  end
end
