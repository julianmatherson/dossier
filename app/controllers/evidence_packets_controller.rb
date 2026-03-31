class EvidencePacketsController < AuthenticatedController
  def show
    @customer = current_workspace.customers.find(params[:customer_id])
    @packet = EvidencePackets::Assembler.new(customer: @customer).call

    EventWriter.call(
      workspace: current_workspace,
      event_type: "evidence_exported",
      actor: current_user,
      subject: @customer,
      payload: { summary: "Evidence packet prepared for #{@customer.display_name}." }
    )
  end
end
