module Settings
  class IntegrationsController < AuthenticatedController
    require_workspace_permission :integrations

    def index
      @integrations = current_workspace.integrations.order(:provider)
      @providers = %w[Stripe Postmark Twilio Calendly Gmail Outlook]
    end
  end
end
