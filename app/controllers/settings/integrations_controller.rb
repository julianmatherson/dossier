module Settings
  class IntegrationsController < AuthenticatedController
    def index
      @integrations = current_workspace.integrations.order(:provider)
      @providers = %w[Stripe Postmark Twilio Calendly Gmail Outlook]
    end
  end
end
