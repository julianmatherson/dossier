module EvidencePackets
  class Assembler
    def initialize(customer:)
      @customer = customer
    end

    def call
      {
        customer: @customer,
        jobs: @customer.jobs.includes(:appointments, :invoices).order(created_at: :desc),
        appointments: @customer.appointments.order(starts_at: :desc),
        invoices: @customer.invoices.order(created_at: :desc),
        policy_acknowledgments: @customer.policy_acknowledgments.includes(:policy_template).order(created_at: :desc),
        events: @customer.workspace.events.where(subject: @customer).recent_first
      }
    end
  end
end
